class AutoTag < ActiveRecord::Migration
  def self.up
    fortunes = Fortune.find(:all)

    fortunes.each do |f|
      if f.source.match(/anti_murphy/)
        f.source = "murphy"
        f.tag_with("anti")
      elsif f.source.match(/dune/)
        f.tag_with(f.source)
        f.source = "dune"
      elsif f.source.match(/Eccl/)
        f.source = "bible"
        f.tag_with("ecclesiastes")
      elsif f.source == "fortunes"
        f.source = "fortune"
        f.tag_with("misc")
      elsif md = f.source.match(/fortune_(.*)/)
        f.source = "fortune"
        f.tag_with(md[1])
      elsif f.source == "Holygrail"
        f.source = "holygrail"
      elsif md = f.source.match(/^murphy_(.*)/)
        f.source = "murphy"
        f.tag_with(md[1])
      elsif f.source.match(/Prov/)
        f.source = "bible"
        f.tag_with("proverbs")
      else
        f.tag_with(f.source)
      end
      f.save
    end
  end

  def self.down
  end
end
