class FixShortNames < ActiveRecord::Migration
  def self.up
    fortunes = Fortune.find(:all)
    fortunes.each do |f|
      begin
      f.short_name.gsub!(/__/, "_")
      f.short_name.gsub!(/_$/, "")
      puts f.short_name
      if f.save
        puts f.short_name
      end
      rescue
      end
    end
  end

  def self.down
  end
end
