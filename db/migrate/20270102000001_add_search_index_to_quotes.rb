class AddSearchIndexToQuotes < ActiveRecord::Migration[8.1]
  # Full-text index for search (Quote.search). The "simple" configuration keeps words exactly as
  # written (no stemming, no stop words). On production this is built by hand first (it takes
  # minutes on ~800,000 quotes, longer than a deploy's release command may run), so if_not_exists.
  def change
    add_index :quotes, "to_tsvector('simple', body)", using: :gin, name: "index_quotes_on_body_tsv", if_not_exists: true
  end
end
