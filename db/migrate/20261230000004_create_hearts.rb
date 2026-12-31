class CreateHearts < ActiveRecord::Migration[8.1]
  def change
    create_table :hearts do |t|
      t.references :quote, null: false, foreign_key: true
      t.string :session_id
      t.string :ip_address

      t.timestamps
    end

    add_index :hearts, [ :quote_id, :session_id ]
  end
end
