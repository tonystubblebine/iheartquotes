class AddCitationToQuotes < ActiveRecord::Migration[8.1]
  def change
    # Where a quote comes from, for quotes that cite a source: the title of the
    # piece and a link to it.
    add_column :quotes, :citation_title, :string
    add_column :quotes, :citation_url, :string
  end
end
