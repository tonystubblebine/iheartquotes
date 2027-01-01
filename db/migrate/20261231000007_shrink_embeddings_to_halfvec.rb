class ShrinkEmbeddingsToHalfvec < ActiveRecord::Migration[8.1]
  DIMENSIONS = 256

  # 512-dimension 32-bit vectors take ~2 KB each, too much for ~800,000 quotes.
  # 256 dimensions at half precision is ~0.5 KB. Voyage's embeddings are Matryoshka
  # embeddings, so an existing vector is shrunk by keeping its first 256 numbers and
  # re-normalizing; nothing has to be embedded again.
  #
  # The HNSW index has to go first (it is built for the old column type). It is
  # rebuilt separately, after embedding, by `bin/rails quotes:index_embeddings`.
  def up
    remove_index :quotes, :embedding, if_exists: true
    execute <<~SQL
      ALTER TABLE quotes ALTER COLUMN embedding TYPE halfvec(#{DIMENSIONS})
      USING l2_normalize(subvector(embedding, 1, #{DIMENSIONS}))::halfvec(#{DIMENSIONS})
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "the dropped dimensions cannot be recovered; re-embed instead"
  end
end
