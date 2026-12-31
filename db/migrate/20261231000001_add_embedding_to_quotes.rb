class AddEmbeddingToQuotes < ActiveRecord::Migration[8.1]
  def change
    enable_extension "vector"

    # 512 dimensions: voyage-4-lite's Matryoshka output, a good size/quality trade-off.
    add_column :quotes, :embedding, :vector, limit: 512
    add_column :quotes, :embedding_model, :string
    add_index :quotes, :embedding, using: :hnsw, opclass: :vector_cosine_ops
  end
end
