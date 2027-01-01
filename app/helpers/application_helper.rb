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
    tag.p(safe_join([ "From ", external_link(label, quote.citation_url) ]), class: "citation")
  end

  # A link to another site, only ever to an http(s) address; otherwise just the label.
  def external_link(label, url, **options)
    return label unless url.to_s.match?(%r{\Ahttps?://}i)

    link_to label, url, rel: "noopener", **options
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
    Quote.split_attribution(text)
  end
end
