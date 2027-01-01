class Tag < ApplicationRecord
  has_many :taggings, dependent: :destroy
  has_many :quotes, through: :taggings

  validates :name, presence: true, uniqueness: true

  # Most-used tags, alphabetized by display name. Counting every tagging is
  # expensive on a big collection, so the answer is kept for an hour.
  def self.popular(limit = 100)
    Rails.cache.fetch([ "tags/popular", limit ], expires_in: 1.hour) do
      joins(:taggings).group(:id).order(Arel.sql("COUNT(taggings.id) DESC"), :id)
        .limit(limit).to_a.sort_by(&:display_name)
    end
  end

  # "Bernard of Clairvaux" -> "bernard_of_clairvaux": the category name for an author or topic.
  def self.slugify(name)
    I18n.transliterate(name.to_s).downcase.gsub(/[^a-z0-9]+/, "_").squeeze("_").delete_prefix("_").delete_suffix("_").first(100)
  end

  # The category whose name is exactly this text (ignoring case, punctuation and accents), if any.
  def self.exact(text)
    slug = slugify(text)
    slug.present? ? find_by(name: slug) : nil
  end

  # Splits `foo "bar baz", qux` into ["foo", "bar baz", "qux"].
  def self.parse(list)
    list = list.to_s.dup
    names = []
    list.gsub!(/"(.*?)"\s*/) { names << $1; "" }
    names.concat list.tr(",", " ").split(/\s+/)
    names.map(&:strip).reject(&:empty?)
  end

  def display_name
    name.tr("_", " ").downcase
  end

  def related_tags(limit = 15)
    Tag.where(id: Tagging.where(quote_id: taggings.select(:quote_id)).where.not(tag_id: id).select(:tag_id))
       .limit(limit)
  end

  def to_s
    name
  end
end
