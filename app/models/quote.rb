class Quote < ApplicationRecord
  has_many :taggings, dependent: :destroy
  has_many :tags, through: :taggings
  has_many :hearts, dependent: :destroy
  has_neighbors :embedding

  before_validation :set_counts
  before_validation :set_slug, on: :create

  validates :body, presence: true
  validates :slug, presence: true, uniqueness: true
  validates :citation_title, length: { maximum: 500 }
  validates :attribution_name, length: { maximum: 500 }
  validate { web_address_only(:citation_url) }
  validate { web_address_only(:attribution_url) }
  validates :text_key, uniqueness: { message: "matches a quote that already exists" }, allow_nil: true

  # How many nearest neighbors to fetch before collapsing duplicate copies.
  # pgvector's HNSW index returns at most hnsw.ef_search (40 by default) rows anyway.
  SIMILAR_CANDIDATES = 40

  # Which quotes we ask search engines to index, and list in the sitemap. All of them: quote pages
  # carry more than the quote itself (its author and category, a source citation, related quotes).
  # Narrow this here if Search Console ever shows thin pages are a problem.
  scope :indexable, -> { all }

  scope :embedded, -> { where.not(embedding: nil) }
  scope :unembedded, -> { where(embedding: nil) }
  scope :top, -> { order(score: :desc, id: :asc) }

  # Quotes carrying any of the given tag names.
  scope :tagged_with, ->(names) {
    names = Array(names)
    names.empty? ? all : where(id: Tagging.joins(:tag).where(tags: { name: names }).select(:quote_id))
  }

  class << self
    # The text reduced to lowercase letters and digits, so copies of a quote
    # that differ only in punctuation, spacing or case compare equal.
    def normalize(text)
      text.to_s.downcase.gsub(/[^[:alnum:]]/, "")
    end

    # ["Quote text", "Author"] when the last lines start with "--", else [text, nil].
    def split_attribution(text)
      lines = text.to_s.lines
      index = lines.rindex { |line| line.match?(/\A\s*(-{1,3}|\u2014)\s*\S/) }
      return [ text.to_s, nil ] if index.nil? || index.zero?

      attribution = lines[index..].join.sub(/\A\s*(-{1,3}|\u2014)\s*/, "").squish
      [ lines[0...index].join.strip, attribution ]
    end

    def text_key(text)
      Digest::MD5.hexdigest(normalize(text))
    end

    # Lookup by slug, falling back to the numeric id that old permalinks used.
    def find_by_slug_or_id!(value)
      find_by(slug: value) || (value.to_s.match?(/\A\d+\z/) ? find(value) : raise(ActiveRecord::RecordNotFound))
    end

    # Splits "calvin+xfiles" or "calvin xfiles" into source names.
    def parse_sources(value)
      value.to_s.split(/[\s+]+/).reject(&:blank?)
    end

    # Quotes containing these words, in this order (exact words: no stemming), best loved first.
    # Served by the GIN index on to_tsvector('simple', body).
    def search(text, limit: 100)
      where("to_tsvector('simple', body) @@ phraseto_tsquery('simple', ?)", text)
        .order(score: :desc, character_count: :asc, id: :asc).limit(limit)
    end

    # Quotes containing any of the longer words in the text, best loved first. A rougher stand-in for
    # search by meaning when we cannot afford an embedding.
    def search_words(text, limit: 10)
      words = text.to_s.downcase.scan(/[[:alpha:]]{5,}/).uniq.first(6)
      return none if words.empty?

      where("to_tsvector('simple', body) @@ to_tsquery('simple', ?)", words.join(" | "))
        .order(score: :desc, id: :asc).limit(limit)
    end

    # Quotes closest in meaning to a query vector, one copy of each, nearest first.
    def closest_to(vector, limit: 10)
      candidates = nearest_neighbors(:embedding, vector, distance: "cosine").limit(SIMILAR_CANDIDATES).to_a
      candidates.group_by(&:dedupe_key).values
        .map { |copies| copies.min_by { |quote| [ -quote.score, quote.id ] } }
        .first(limit)
    end

    # A random quote, optionally narrowed by source tag(s) and size limits.
    def random(source: nil, max_lines: nil, min_lines: nil, max_characters: nil, min_characters: nil)
      scope = all
      scope = scope.where(line_count: ..max_lines.to_i) if max_lines.present?
      scope = scope.where(line_count: min_lines.to_i..) if min_lines.present?
      scope = scope.where(character_count: ..max_characters.to_i) if max_characters.present?
      scope = scope.where(character_count: min_characters.to_i..) if min_characters.present?

      sources = parse_sources(source)
      return random_within_sources(scope, sources) if sources.any?

      # Counting every quote to pick an offset is slow with ~800,000 quotes. Instead jump to a
      # random id and take the next quote that fits (uses the primary key; gaps in the ids
      # make a few quotes slightly likelier, which doesn't matter for a random quote).
      lowest, highest = scope.minimum(:id), scope.maximum(:id)
      return nil unless lowest

      pick = SecureRandom.random_number(lowest..highest)
      scope.where("quotes.id >= ?", pick).order(:id).first || scope.order(:id).first
    end

    def random_within_sources(scope, sources)
      scope = scope.tagged_with(sources)
      count = scope.count
      count.zero? ? nil : scope.order(:id).offset(SecureRandom.random_number(count)).first
    end

    # { "geek" => [["esr", 12], ["math", 40]], ... }
    def genres
      Rails.cache.fetch("quotes/genres", expires_in: 1.hour) do
        group(:genre, :source).order(:genre, :source).count
          .group_by { |(genre, _), _| genre.presence || "other" }
          .transform_values { |rows| rows.map { |(_, source), total| [ source, total ] } }
      end
    end

    # Embeds quotes that don't have an embedding yet, a batch at a time, and
    # returns how many it did. Safe to re-run: it picks up where it left off.
    def embed_missing!(client: VoyageClient.new, batch_size: 100)
      done = 0
      unembedded.in_batches(of: batch_size) do |batch|
        quotes = batch.to_a
        vectors = client.embed(quotes.map(&:embedding_text), input_type: "document")
        store_embeddings(quotes.map(&:id), vectors, client.model)
        done += quotes.size
        yield done if block_given?
      end
      done
    end

    # A URL name from the first line of the text: lowercase words joined by underscores,
    # cut at a word boundary to about 100 characters.
    # One UPDATE for a whole batch (single-row updates are far too slow at this scale).
    def store_embeddings(ids, vectors, model)
      texts = vectors.map { |vector| "[#{vector.join(',')}]" }
      connection.execute(sanitize_sql_array([
        "UPDATE quotes SET embedding = v.e::halfvec(#{VoyageClient::DIMENSIONS}), embedding_model = ? " \
        "FROM unnest(ARRAY[?]::bigint[], ARRAY[?]::text[]) AS v(id, e) WHERE quotes.id = v.id",
        model, ids, texts
      ]))
    end

    def make_slug(text)
      slug = text.to_s[/\w.*$/m].to_s.lines.first.to_s
        .gsub(/\s+/, "_").gsub(/[^a-z0-9_]/i, "").gsub(/__+/, "_").delete_suffix("_").downcase
      return slug if slug.length <= 100

      cut = slug.first(100)
      (cut.include?("_") ? cut.sub(/_[^_]*\z/, "") : cut)
    end
  end

  def to_param
    slug
  end

  # The next quote in the same source (or tag), by id.
  def next_in(source = self.source)
    Quote.tagged_with(Quote.parse_sources(source)).where("quotes.id > ?", id).order(:id).first
  end

  def previous_in(source = self.source)
    Quote.tagged_with(Quote.parse_sources(source)).where("quotes.id < ?", id).order(id: :desc).first
  end

  # What gets embedded: the quote with its "-- Author" line, which carries meaning too.
  def embedding_text
    body.squish
  end

  def dedupe_key
    Quote.normalize(body)
  end

  # Quotes closest in meaning to this one: never a copy of this quote, and one
  # copy of each result (the best-loved, then oldest). Empty until embeddings exist.
  def similar(limit = 5)
    return [] unless embedding && Rails.configuration.x.similar_quotes

    candidates = nearest_neighbors(:embedding, distance: "cosine").limit(SIMILAR_CANDIDATES).to_a
    candidates.group_by(&:dedupe_key).except(dedupe_key).values
      .map { |copies| copies.min_by { |quote| [ -quote.score, quote.id ] } }
      .first(limit)
  end

  def tag_names
    tags.map(&:name)
  end

  # Replaces this quote's tags from a list like: foo "bar baz", qux
  def tag_list=(list)
    self.tags = Tag.parse(list).uniq.map { |name| Tag.find_or_create_by!(name: name) }
  end

  def as_api_json(permalink)
    { quote: body.strip, source: source, tags: tag_names, link: permalink,
      citation_title: citation_title, citation_url: citation_url,
      attribution_name: attribution_name, attribution_url: attribution_url }
  end

  def indexable?
    true
  end

  def attributed?
    attribution_name.present? || attribution_url.present?
  end

  def cited?
    citation_title.present? || citation_url.present?
  end

  private

  # Links shown to visitors must be plain http(s) addresses (never javascript: and the like).
  def web_address_only(attribute)
    value = self[attribute]
    return if value.blank?

    uri = URI.parse(value)
    valid = uri.is_a?(URI::HTTP) && uri.host.present? && value.length <= 2000
    errors.add(attribute, "must be an http or https address") unless valid
  rescue URI::InvalidURIError
    errors.add(attribute, "must be an http or https address")
  end

  def set_counts
    self.body = body.gsub(/\r\n?/, "\n") if body
    self.text_key = Quote.text_key(body)
    self.character_count = body.to_s.length
    self.line_count = body.to_s.count("\n")
  end

  def set_slug
    return if slug.present?

    base = self.class.make_slug(body).presence || source.presence || "quote"
    candidate = base
    index = 1
    candidate = "#{base}_#{index += 1}" while Quote.exists?(slug: candidate)
    self.slug = candidate
  end
end
