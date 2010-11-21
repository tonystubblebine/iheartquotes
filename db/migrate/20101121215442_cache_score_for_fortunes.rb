class CacheScoreForFortunes < ActiveRecord::Migration
  def self.up
    add_column :fortunes, :score, :integer, :default => 0
    
    Fortune.find_each do |f|
      f.score = f.hearts.size
      f.save
    end
  end

  def self.down
    remove_column :fortune, :score
  end
end
