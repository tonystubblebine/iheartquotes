class RemoveEmbeddingIndexFromQuotes < ActiveRecord::Migration[8.1]
  # The HNSW index made every write to a quote (updates, deletes, merging
  # duplicates) re-insert its vector into the graph: a dedupe that takes seconds
  # without it ran for hours on a small production database. At tens of
  # thousands of quotes an exact cosine scan is fast (~60 ms), so no index.
  # Revisit (add it back with `using: :hnsw, opclass: :vector_cosine_ops`) if the
  # collection grows past a few hundred thousand quotes.
  def change
    remove_index :quotes, :embedding, using: :hnsw, opclass: :vector_cosine_ops, if_exists: true
  end
end
