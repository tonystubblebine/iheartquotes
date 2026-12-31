class Quote < ApplicationRecord
  has_many :taggings, dependent: :destroy
  has_many :tags, through: :taggings
  has_many :hearts, dependent: :destroy

  before_validation :set_counts
  before_validation :set_slug, on: :create

  validates :body, presence: true
  validates :slug, presence: true, uniqueness: true

  scope :top, -> { order(score: :desc, id: :asc) }

  # Quotes carrying any of the given tag names.
  scope :tagged_with, ->(names) {
    names = Array(names)
    names.empty? ? all : where(id: Tagging.joins(:tag).where(tags: { name: names }).select(:quote_id))
  }

  class << self
    # Lookup by slug, falling back to the numeric id that old permalinks used.
    def find_by_slug_or_id!(value)
      find_by(slug: value) || (value.to_s.match?(/\A\d+\z/) ? find(value) : raise(ActiveRecord::RecordNotFound))
    end

    # Splits "calvin+xfiles" or "calvin xfiles" into source names.
    def parse_sources(value)
      value.to_s.split(/[\s+]+/).reject(&:blank?)
    end

    # A random quote, optionally narrowed by source tag(s) and size limits.
    def random(source: nil, max_lines: nil, min_lines: nil, max_characters: nil, min_characters: nil)
      scope = tagged_with(parse_sources(source))
      scope = scope.where(line_count: ..max_lines.to_i) if max_lines.present?
      scope = scope.where(line_count: min_lines.to_i..) if min_lines.present?
      scope = scope.where(character_count: ..max_characters.to_i) if max_characters.present?
      scope = scope.where(character_count: min_characters.to_i..) if min_characters.present?

      count = scope.count
      count.zero? ? nil : scope.order(:id).offset(SecureRandom.random_number(count)).first
    end

    # { "geek" => [["esr", 12], ["math", 40]], ... }
    def genres
      group(:genre, :source).order(:genre, :source).count
        .group_by { |(genre, _), _| genre.presence || "other" }
        .transform_values { |rows| rows.map { |(_, source), total| [ source, total ] } }
    end

    def make_slug(text)
      text.to_s[/\w.*$/m].to_s.lines.first.to_s
        .gsub(/\s+/, "_").gsub(/[^a-z0-9_]/i, "").gsub(/__+/, "_").delete_suffix("_").downcase
        .first(200)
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

  def tag_names
    tags.map(&:name)
  end

  # Replaces this quote's tags from a list like: foo "bar baz", qux
  def tag_list=(list)
    self.tags = Tag.parse(list).uniq.map { |name| Tag.find_or_create_by!(name: name) }
  end

  def as_api_json(permalink)
    { quote: body.strip, source: source, tags: tag_names, link: permalink }
  end

  private

  def set_counts
    self.body = body.gsub(/\r\n?/, "\n") if body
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
