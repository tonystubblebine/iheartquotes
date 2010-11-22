# Methods added to this helper will be available to all templates in the application.
module ApplicationHelper

  def longest_line(text)
    longest = 0
    current = 0
    text.split("").each do |char|
      if char == "\n" and current > longest
        longest = current
        current = 0
      elsif char == "\n"
        current = 0
      else
        current += 1
      end
    end
    longest
  end

  def scale_font(text)
    longest = longest_line(text)
    if longest == 0 or longest <= 37
      return "font-size: 100%; line-height: 100%"
    elsif longest < 80 
      percentage = sprintf("%.2f", ((37.0/80)*100)) + "%" 
      return "font-size: #{sprintf("%.2f", ((37.0/80)*100))}%; line-height: #{sprintf("%.0f", ((37.0/80)*60))}px;"
    elsif longest < text.length
      return "font-size: 16px; line-height: 18px;"
    end
  end

  def format_fortune(fortune)
    if fortune.match(/^"/) and fortune.match(/."/)
      fortune.sub!(/"/, "&ldquo;")
      fortune.sub!(/(.+)"/, '\1&rdquo;')
    end
    simple_format(fortune)
  end
end
