module ApplicationHelper
  # A size class for showing a quote: short ones large, long ones at reading size.
  def quote_size(text)
    text = text.to_s.strip
    if text.length <= 110 && text.count("\n") <= 1
      "lg"
    elsif text.length <= 280
      "md"
    else
      "sm"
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

  # "From <title>" linking to the cited piece, for quotes that have a citation.
  def citation_link(quote)
    return unless quote.cited?

    label = quote.citation_title.presence || URI.parse(quote.citation_url).host
    inner = quote.citation_url.present? ? link_to(label, quote.citation_url, rel: "noopener") : label
    tag.p(safe_join([ "From ", inner ]), class: "citation")
  end

  # Quote text as paragraphs, with a trailing "-- Author" line set apart.
  def format_quote(text)
    body, attribution = split_attribution(text.to_s.strip)
    html = simple_format(quote_html(body), {}, sanitize: false)
    return html unless attribution

    html + tag.p("\u2014 #{attribution}", class: "attribution")
  end

  # ["Quote text", "Author"] when the last lines start with "--", else [text, nil].
  def split_attribution(text)
    lines = text.lines
    index = lines.rindex { |line| line.match?(/\A\s*(-{1,3}|\u2014)\s*\S/) }
    return [ text, nil ] if index.nil? || index.zero?

    attribution = lines[index..].join.sub(/\A\s*(-{1,3}|\u2014)\s*/, "").squish
    [ lines[0...index].join.strip, attribution ]
  end
end
