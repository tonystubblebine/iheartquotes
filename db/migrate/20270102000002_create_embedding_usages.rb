class CreateEmbeddingUsages < ActiveRecord::Migration[8.1]
  # One row per UTC day: how many query embeddings the MCP server has paid for (see EmbeddingUsage).
  def change
    create_table :embedding_usages do |t|
      t.date :day, null: false
      t.integer :count, null: false, default: 0
      t.timestamps
    end
    add_index :embedding_usages, :day, unique: true
  end
end
