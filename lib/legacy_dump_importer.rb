require "strscan"

# Imports quotes, tags, taggings and hearts from the original site's MySQL dump
# (db/legacy/mysql_dump_2006.sql) without needing MySQL. Legacy ids are kept so
# old numeric permalinks (/fortune/show/123) still resolve.
class LegacyDumpImporter
  Result = Struct.new(:quotes, :tags, :taggings, :hearts, keyword_init: true)

  ESCAPES = { "n" => "\n", "r" => "\r", "t" => "\t", "0" => "", "b" => "\b", "Z" => "\x1A" }.freeze

  def initialize(path)
    @path = path
  end

  def import!
    rows = parse
    Quote.transaction do
      import_quotes(rows["fortunes"])
      tags = import_tags(rows["tags"])
      taggings = import_taggings(rows["taggings"], tags)
      hearts = import_hearts(rows["hearts"])
      reset_sequences
      Quote.connection.execute("UPDATE quotes SET score = (SELECT COUNT(*) FROM hearts WHERE hearts.quote_id = quotes.id)")
      Result.new(quotes: Quote.count, tags: Tag.count, taggings: taggings, hearts: hearts)
    end
  end

  # { "fortunes" => [[id, short_name, ...], ...], "tags" => [...] }
  def parse
    tables = Hash.new { |h, k| h[k] = [] }
    File.foreach(@path, encoding: "UTF-8") do |line|
      next unless (m = line.match(/\AINSERT INTO `(\w+)` VALUES /))

      tables[m[1]].concat parse_tuples(line, m.end(0))
    end
    tables
  end

  private

  def parse_tuples(line, start)
    ss = StringScanner.new(line)
    ss.pos = start
    tuples = []
    until ss.eos? || ss.check(/;/)
      ss.skip(/,/)
      ss.skip(/\(/) or raise "bad tuple at #{ss.pos}"
      tuple = []
      loop do
        tuple << parse_value(ss)
        break if ss.skip(/\)/)

        ss.skip(/,/) or raise "bad value separator at #{ss.pos}"
      end
      tuples << tuple
    end
    tuples
  end

  def parse_value(ss)
    if ss.skip(/'/)
      str = +""
      loop do
        if ss.skip(/\\/)
          c = ss.getch
          str << (ESCAPES[c] || c)
        elsif ss.skip(/''/)
          str << "'"
        elsif ss.skip(/'/)
          break
        elsif (chunk = ss.scan(/[^'\\]+/))
          str << chunk
        else
          raise "unterminated string at #{ss.pos}"
        end
      end
      str
    elsif ss.skip(/NULL/)
      nil
    elsif (num = ss.scan(/-?\d+(\.\d+)?/))
      num.include?(".") ? num.to_f : num.to_i
    else
      raise "unexpected token at #{ss.pos}: #{ss.peek(20).inspect}"
    end
  end

  def time(value)
    value.present? ? Time.utc(*value.scan(/\d+/).map(&:to_i)) : Time.current
  end

  # fortunes: id, short_name, fortune, source, created_at, genre, line_count, character_count
  def import_quotes(rows)
    seen = Set.new
    rows.each_slice(1000) do |slice|
      records = slice.filter_map do |id, short_name, text, source, created_at, genre, *_|
        next if text.blank?

        text = text.gsub(/\r\n?/, "\n")

        slug = short_name.presence || Quote.make_slug(text).presence || "quote_#{id}"
        slug = "#{slug}_#{id}" unless seen.add?(slug)
        created = time(created_at)
        {
          id: id, slug: slug, body: text, source: source, genre: genre,
          line_count: text.count("\n"), character_count: text.length,
          created_at: created, updated_at: created
        }
      end
      Quote.insert_all!(records) if records.any?
    end
  end

  # tags: id, name, created_at, raw_name. Returns { legacy_id => tag_id }.
  def import_tags(rows)
    by_name = {}
    mapping = {}
    rows.each do |id, name, created_at, raw_name|
      next if name.blank?

      by_name[name] ||= Tag.create!(id: id, name: name, raw_name: raw_name, created_at: time(created_at)).id
      mapping[id] = by_name[name]
    end
    mapping
  end

  # taggings: id, tag_id, taggable_type, taggable_id, created_at, raw_name
  def import_taggings(rows, tag_ids)
    quote_ids = Quote.pluck(:id).to_set
    pairs = rows.filter_map do |_id, tag_id, type, quote_id, created_at, _raw|
      tag_id = tag_ids[tag_id]
      next unless type == "Fortune" && tag_id && quote_ids.include?(quote_id)

      [ quote_id, tag_id, time(created_at) ]
    end.uniq { |quote_id, tag_id, _| [ quote_id, tag_id ] }

    pairs.each_slice(5000) do |slice|
      Tagging.insert_all!(slice.map { |q, t, at| { quote_id: q, tag_id: t, created_at: at, updated_at: at } })
    end
    pairs.size
  end

  # hearts: id, fortune_id, session_id, ip_address, created_at
  def import_hearts(rows)
    quote_ids = Quote.pluck(:id).to_set
    records = rows.filter_map do |id, quote_id, session_id, ip, created_at|
      next unless quote_ids.include?(quote_id)

      at = time(created_at)
      { id: id, quote_id: quote_id, session_id: session_id, ip_address: ip, created_at: at, updated_at: at }
    end
    records.each_slice(5000) { |slice| Heart.insert_all!(slice) }
    records.size
  end

  def reset_sequences
    %w[quotes tags taggings hearts].each { |table| Quote.connection.reset_pk_sequence!(table) }
  end
end
