class AddMetaDataToFortunes < ActiveRecord::Migration
  def self.up
    add_column :fortunes, :author, :string
    add_column :fortunes, :twitter_link, :string
    add_column :fortunes, :tumblr_link, :string
    add_column :fortunes, :facebook_link, :string
    add_column :fortunes, :submitter, :string
    add_column :fortunes, :twitter_retweets, :integer
    add_column :fortunes, :twitter_favorites, :integer
    add_column :fortunes, :facebook_likes, :integer
    add_column :fortunes, :tumblr_likes, :integer
    add_column :fortunes, :tumblr_reblogs, :integer
  end

  def self.down
    remove_column :fortunes, :author
    remove_column :fortunes, :twitter_link
    remove_column :fortunes, :tumblr_link
    remove_column :fortunes, :facebook_link
    remove_column :fortunes, :submitter
    remove_column :fortunes, :twitter_retweets
    remove_column :fortunes, :twitter_favorites
    remove_column :fortunes, :facebook_likes
    remove_column :fortunes, :tumblr_likes
    remove_column :fortunes, :tumblr_reblogs
  end
end
