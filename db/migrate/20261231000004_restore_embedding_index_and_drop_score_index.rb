class RestoreEmbeddingIndexAndDropScoreIndex < ActiveRecord::Migration[8.1]
  # The exact scan I switched to after dropping the HNSW index (~60 ms locally)
  # took 4+ seconds on the small production database (32 MB of buffers), so
  # quote pages with "More like this" took 8-12 s. The index is back, now that
  # the bulk writes (the dedupe) are done.
  #
  # On production the index was built by hand first, since the build takes
  # longer than a deploy's release command may run; if_not_exists makes this a
  # no-op there.
  #
  # The index on score goes so heart clicks (which only change score) can be
  # cheap in-place updates that don't touch the HNSW graph. Top Quotes sorts
  # ~37k rows instead, which takes milliseconds.
  def change
    add_index :quotes, :embedding, using: :hnsw, opclass: :vector_cosine_ops, if_not_exists: true
    remove_index :quotes, :score, if_exists: true
  end
end
