class CreateHearts < ActiveRecord::Migration
  def self.up
    create_table :hearts do |t|
      t.column :fortune_id, :integer
      t.column :session_id, :string
      t.column :ip_address, :string
      t.column :created_at, :datetime
    end
    add_index :hearts, :fortune_id
  end

  def self.down
    drop_table :hearts
  end
end
