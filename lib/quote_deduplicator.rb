# Merges quotes whose text is the same apart from punctuation, spacing and case
# (the original fortune files overlapped a lot). For each group the keeper is
# the quote with the most hearts, then the oldest. The others' hearts and tags
# move to the keeper and the others are deleted. Old links to them stop working.
#
# Dry run by default; pass apply: true to change the database.
class QuoteDeduplicator
  Result = Struct.new(:groups, :removed, :remaining, :applied, keyword_init: true)

  def initialize(apply: false, out: $stdout)
    @apply = apply
    @out = out
  end

  def call
    rows = Quote.pluck(:id, :body, :score)
    groups = rows.group_by { |_id, body, _score| Quote.text_key(body) }
    merges = groups.values.select { |g| g.size > 1 }.flat_map do |group|
      keeper = group.min_by { |id, _body, score| [ -score, id ] }
      (group - [ keeper ]).map { |loser| [ loser.first, keeper.first ] }
    end

    result = Result.new(groups: merges.map(&:last).uniq.size, removed: merges.size,
                        remaining: rows.size - merges.size, applied: @apply)
    @out.puts "#{rows.size} quotes: #{result.groups} have copies; #{result.removed} copies " \
              "#{@apply ? 'removed' : 'would be removed'}, leaving #{result.remaining}."
    apply(merges, groups) if @apply
    result
  end

  private

  def apply(merges, groups)
    Quote.transaction do
      conn = Quote.connection
      if merges.any?
        conn.execute("CREATE TEMP TABLE quote_merges (loser_id bigint PRIMARY KEY, keeper_id bigint NOT NULL) ON COMMIT DROP")
        merges.each_slice(5000) do |slice|
          conn.execute(Quote.sanitize_sql_array([
            "INSERT INTO quote_merges SELECT * FROM unnest(ARRAY[?]::bigint[], ARRAY[?]::bigint[])",
            slice.map(&:first), slice.map(&:last)
          ]))
        end
        conn.execute(<<~SQL)
          INSERT INTO taggings (quote_id, tag_id, created_at, updated_at)
          SELECT DISTINCT m.keeper_id, t.tag_id, now(), now()
          FROM taggings t JOIN quote_merges m ON m.loser_id = t.quote_id
          ON CONFLICT (quote_id, tag_id) DO NOTHING
        SQL
        conn.execute("DELETE FROM taggings WHERE quote_id IN (SELECT loser_id FROM quote_merges)")
        conn.execute("UPDATE hearts SET quote_id = m.keeper_id FROM quote_merges m WHERE hearts.quote_id = m.loser_id")
        conn.execute(<<~SQL)
          UPDATE quotes SET score = (SELECT COUNT(*) FROM hearts WHERE hearts.quote_id = quotes.id)
          WHERE id IN (SELECT DISTINCT keeper_id FROM quote_merges)
        SQL
        conn.execute("DELETE FROM quotes WHERE id IN (SELECT loser_id FROM quote_merges)")
      end
      store_text_keys(groups, merges.map(&:first).to_set)
    end
  end

  # Gives every surviving quote its text_key, which also blocks future duplicates.
  def store_text_keys(groups, removed_ids)
    pairs = groups.flat_map { |key, group| group.filter_map { |id, _, _| [ id, key ] unless removed_ids.include?(id) } }
    pairs.each_slice(2000) do |slice|
      Quote.connection.execute(Quote.sanitize_sql_array([
        "UPDATE quotes SET text_key = v.k FROM unnest(ARRAY[?]::bigint[], ARRAY[?]::text[]) AS v(id, k) WHERE quotes.id = v.id",
        slice.map(&:first), slice.map(&:last)
      ]))
    end
  end
end
