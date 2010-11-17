class AddSourceToTags < ActiveRecord::Migration
  def self.up
    fortunes = Fortune.find(:all)
    fortunes.each do |fortune|
      tag = Tag.find_or_create_by_name(fortune.source)

      unless fortune.taggings.to_a.find{|x| x.tag_id = tag.id}
        fortune.taggings << Tagging.create(:taggable => fortune,
            :tag => tag)
      end
    end
  end

  def self.down
  end
end
