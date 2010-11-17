class AddTags < ActiveRecord::Migration
  def self.up
    create_table :tags do |t|
      t.column :name, :string
      t.column :created_at, :datetime
    end
    add_index :tags, :name

    create_table :taggings do |t|
      t.column :tag_id, :integer
      t.column :taggable_type, :string
      t.column :taggable_id, :integer
      t.column :created_at, :datetime
    end
  end

  def self.down
  end
end
