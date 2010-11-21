class Fortune < ActiveRecord::Base
  acts_as_taggable
  has_many :hearts
  validates_uniqueness_of :short_name

  def to_json(*a)
    {
      'json_class' => self.class.name,
      'quote'      => quote.strip,
      'source'     => source,
      'tags'       => tag_list,
      'link'       => link,
    }.to_json(*a)
  end

  # for some reason to_json was choking if i just called self.tags. 
  def tag_list
    self.tags.map{|a| a.name}
  end
   
  def quote 
    fortune
  end

  def link
    "http://iheartquotes.com/fortune/show/#{id}"
  end

  def next(source = self.source)
    sources = source.split(/ |\+/)
    f = Fortune.find(:first, 
                     :from => "fortunes, taggings, tags",
                     :conditions => [
                     "fortunes.id > ? 
                      and taggable_id = fortunes.id
                      and taggable_type = ?
                      and tags.id = tag_id
                      and tags.name in (?)", self.id, Fortune.to_s,
                      sources])
  end

  def previous 
    f = Fortune.find(:first, :conditions => 
             ["id < ? and source = ?", self.id, self.source], 
             :order => "id DESC")
  end

  def self.get_genres
    genres = {}
    result = ActiveRecord::Base.connection.select_all("select distinct(genre) from fortunes")
    result.each do |r|
      genres[r["genre"]] = sources = ActiveRecord::Base.connection.select_all("select source, count(source) as total from fortunes where genre = '#{r['genre']}' group by source order by source")   
    end
    genres
  end

  def self.make_short_name(fortune_text)
    md = fortune_text.match(/(\w.*)$/)
    return nil unless md
    short_name = md[1]
    short_name.gsub!(/\s+/, "_")
    short_name.gsub!(/[^a-z0-9_]/i, "")
    short_name.gsub!(/__+/, "_")
    short_name.downcase!
    short_name
  end 

  def self.find_popular
    self.find_by_sql(
      "SELECT distinct(fortunes.id), fortunes.*
       FROM   fortunes, hearts
       WHERE  fortunes.id = fortune_id
       ORDER  by hearts.created_at DESC
       LIMIT  3")
  end

  def self.find_popular_by_tag(tag, limit=3)
    self.find_by_sql([
      "SELECT distinct(fortunes.id), fortunes.*, hearts.created_at as hearts_created_at
       FROM   fortunes, hearts, taggings
       WHERE  taggings.tag_id = ?
              AND taggable_type = ?
              AND taggable_id = fortunes.id
              AND fortunes.id = fortune_id
       ORDER  by hearts.created_at DESC
       LIMIT  ?",
       tag.id, Fortune.to_s, limit])
  end

  def self.find_rand(args)
    sources = args[:source] ? args[:source].split(/\s|\+/) : []
    conditions = []
    bindings = []
    from = "fortunes"
    if sources.length > 0
      conditions << "taggable_id = fortunes.id and taggable_type = ? and tags.id = tag_id and name in (?)"
      bindings << Fortune.to_s
      bindings << sources
      from = "fortunes, taggings, tags"
    end
    if args[:max_lines]
      conditions << "line_count  <= ?"
      bindings << args[:max_lines]
    end
    if args[:min_lines]
      conditions << "line_count >= ?"
      bindings << args[:min_lines]
    end
    if args[:max_characters]
      conditions << "character_count <= ?"
      bindings << args[:max_characters]
    end
    if args[:min_characters]
      conditions << "character_count <= ?"
      bindings << args[:min_characters]
    end
    if conditions.length > 0 and bindings.length > 0
      Fortune.find(:first, :order => "random()", 
                   :select => "fortunes.*",
                   :from => from,
                   :conditions => [ conditions.join(" AND "), *bindings ])
    else
      Fortune.find(:first, :order => "random()")
    end
  end
end
