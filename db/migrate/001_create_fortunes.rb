class CreateFortunes < ActiveRecord::Migration
  def self.up
    create_table :fortunes do |t|
      t.column :short_name, :string, :unique => true
      t.column :fortune, :text
      t.column :source, :string
      t.column :created_at, :datetime
    end
    #execute "alter table fortunes add constraint unique (short_name)"
    add_index :fortunes, :short_name
  end

  def self.down
    drop_table :fortunes
  end
end
