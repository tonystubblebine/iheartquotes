class TagRawName < ActiveRecord::Migration
  def self.up
    #add_column :taggings, :raw_name, :string
    add_column :tags, :raw_name, :string
  end

  def self.down
  end
end
