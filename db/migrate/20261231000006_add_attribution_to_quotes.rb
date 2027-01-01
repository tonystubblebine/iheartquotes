class AddAttributionToQuotes < ActiveRecord::Migration[8.1]
  def change
    # Who to credit for the text itself (e.g. the Wikiquote page a quote came from),
    # separate from the citation of the quote's own source.
    add_column :quotes, :attribution_name, :string
    add_column :quotes, :attribution_url, :string
  end
end
