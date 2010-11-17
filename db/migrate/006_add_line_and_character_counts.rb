class AddLineAndCharacterCounts < ActiveRecord::Migration
  def self.up
    #add_column :fortunes, :line_count, :integer
    #add_column :fortunes, :character_count, :integer
    #add_index :fortunes, :line_count
    #add_index :fortunes, :character_count

    fortunes = Fortune.find(:all)
    fortunes.each do |f|
      f.character_count = f.fortune.length
      f.line_count = f.fortune.scan(/\n/).length
      f.save
    end
  end

  def self.down
  end
end
