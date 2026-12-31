class AddTextKeyToQuotes < ActiveRecord::Migration[8.1]
  def change
    # An md5 of the quote's text reduced to lowercase letters and digits, so
    # copies that differ only in punctuation or spacing share a key.
    add_column :quotes, :text_key, :string
    add_index :quotes, :text_key
  end
end
