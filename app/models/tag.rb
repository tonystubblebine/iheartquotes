class Tag < ActiveRecord::Base
  has_many :taggings

  def self.popular_tags(limit = 100)
    Tag.find_by_sql([
      "SELECT tags.*, count(tag_id) as count
       FROM   tags, taggings
       WHERE  tag_id = tags.id
       GROUP BY tag_id, tags.id, tags.name, tags.created_at, tags.raw_name
       ORDER BY count DESC
       LIMIT ?", limit]).sort{|a,b| a.display_name <=> b.display_name }
  end

  def display_name 
      name = self.name.gsub(/_/, " ")
      return name.downcase
  end

  def self.parse(list)
    tag_names = []

    # first, pull out the quoted tags
    list.gsub!(/\"(.*?)\"\s*/ ) { tag_names << $1; "" }

    # then, replace all commas with a space
    list.gsub!(/,/, " ")

    # then, get whatever's left
    tag_names.concat list.split(/\s/)

    # strip whitespace from the names
    tag_names = tag_names.map { |t| t.strip }

    # delete any blank tag names
    tag_names = tag_names.delete_if { |t| t.empty? }
    
    return tag_names
  end

  def related_tags
    Tag.find_by_sql([
      "SELECT distinct(tags.id), tags.*
       FROM   taggings as a, taggings as b, tags
       WHERE  a.tag_id = ?
              AND b.taggable_id = a.taggable_id
              AND b.taggable_type = ?
              AND b.tag_id != ?
              AND tags.id = b.tag_id
       LIMIT 15",
       self.id, Fortune.to_s, self.id ])
  end

  def tagged
    @tagged ||= taggings.collect { |tagging| tagging.taggable }
  end
  
  def on(taggable)
    taggings.create :taggable => taggable
  end
  
  def ==(comparison_object)
    super || name == comparison_object.to_s
  end
  
  def to_s
    name
  end
end
