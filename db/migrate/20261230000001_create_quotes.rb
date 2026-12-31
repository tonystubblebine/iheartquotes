class CreateQuotes < ActiveRecord::Migration[8.1]
  def change
    create_table :quotes do |t|
      t.string :slug, null: false
      t.text :body, null: false
      t.string :source
      t.string :genre
      t.string :author
      t.string :submitter
      t.integer :line_count, null: false, default: 0
      t.integer :character_count, null: false, default: 0
      t.integer :score, null: false, default: 0

      t.timestamps
    end

    add_index :quotes, :slug, unique: true
    add_index :quotes, :source
    add_index :quotes, :score
    add_index :quotes, :line_count
    add_index :quotes, :character_count
  end
end
