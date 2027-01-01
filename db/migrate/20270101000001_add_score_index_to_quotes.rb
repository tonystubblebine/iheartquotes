class AddScoreIndexToQuotes < ActiveRecord::Migration[8.1]
  # "Top quotes" sorts every quote by score. With ~800,000 quotes that needs an index
  # (it was dropped when the collection was small; see RemoveEmbeddingIndex... history).
  def change
    add_index :quotes, [ :score, :id ], order: { score: :desc }, if_not_exists: true
  end
end
