class TaggingsIndexes < ActiveRecord::Migration
  def self.up
    add_index :taggings, :taggable_type
    add_index :taggings, :taggable_id
    add_index :taggings, :tag_id
  end

  def self.down
    remove_index :taggings, :taggable_type
    remove_index :taggings, :taggable_id
    remove_index :taggings, :tag_id
  end
end
