module ApplicationHelper
  def longest_line(text)
    text.to_s.lines.map { |line| line.chomp.length }.max || 0
  end

  # Shrinks the font for quotes with long lines (e.g. wide ASCII art) so they fit.
  def scale_font(text)
    longest = longest_line(text)
    if longest <= 37
      "font-size: 100%; line-height: 100%"
    elsif longest < 80
      format("font-size: %.2f%%; line-height: %.0fpx;", (37.0 / longest) * 100, (37.0 / longest) * 60)
    else
      "font-size: 16px; line-height: 18px;"
    end
  end

  # Escaped HTML for a quote, with curly quotes if the whole thing is quoted.
  def quote_html(text)
    escaped = ERB::Util.html_escape(text.to_s).to_str
    if escaped.start_with?("&quot;") && escaped.rindex("&quot;") > 0
      escaped = escaped.sub("&quot;", "&ldquo;")
      escaped[escaped.rindex("&quot;"), 6] = "&rdquo;"
    end
    escaped.html_safe
  end

  # Like quote_html, but blank lines become <br /> (for embedding in a link).
  def quote_html_inline(text)
    quote_html(text).to_str.gsub(/\n\s*?\n/, "<br />").html_safe
  end

  def format_quote(text)
    simple_format(quote_html(text), {}, sanitize: false)
  end
end
