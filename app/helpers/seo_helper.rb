module SeoHelper
  BRAND = "I \u2665 Quotes".freeze
  CC_LICENSE_URL = "https://creativecommons.org/licenses/by-sa/4.0/".freeze

  # <title>: the page's own title (set by the controller) or one built from the quote/category.
  def seo_heading
    return @page_title if @page_title

    if @quote
      text = "\u201C#{@quote.body.squish.truncate(60, separator: " ")}\u201D"
      @quote.author.present? ? "#{text} \u2014 #{@quote.author}" : text
    elsif @tag
      count = number_with_delimiter(@quotes.total_entries)
      "#{@tag_heading} (#{count})"
    end
  end

  def seo_title
    seo_heading ? "#{seo_heading} \u00B7 #{BRAND}" : BRAND
  end

  def seo_description
    return @page_description if @page_description

    if @quote
      by = " \u2014 #{@quote.author}" if @quote.author.present?
      "\u201C#{@quote.body.squish.truncate(110, separator: " ")}\u201D#{by}. More quotes like this on #{BRAND}.".truncate(160)
    elsif @tag
      first = @quotes.first&.body&.squish&.truncate(80, separator: " ")
      "Read #{number_with_delimiter(@quotes.total_entries)} quotes#{" by #{@tag_author}" if @tag_author}#{", including \u201C#{first}\u201D" if first}.".truncate(160)
    else
      "A collection of quotes, fortunes, anecdotes and quips."
    end
  end

  def seo_robots
    @noindex ? "noindex, follow" : "index, follow"
  end

  # A <script type="application/ld+json"> block. to_json escapes <, > and &, so the data cannot close the tag.
  def json_ld(data)
    tag.script(raw(ERB::Util.json_escape(data.to_json)), type: "application/ld+json")
  end

  def quote_json_ld(quote, url)
    data = { "@context" => "https://schema.org", "@type" => "Quotation", "text" => quote.body.strip, "url" => url, "inLanguage" => "en" }
    data["author"] = { "@type" => "Person", "name" => quote.author } if quote.author.present?
    if quote.cited?
      data["isPartOf"] = { "@type" => "CreativeWork", "name" => quote.citation_title, "url" => quote.citation_url }.compact
    end
    if quote.attributed?
      data["license"] = CC_LICENSE_URL
      data["creditText"] = quote.attribution_name
      data["sourceOrganization"] = { "@type" => "Organization", "name" => "Wikiquote", "url" => quote.attribution_url }.compact
    end
    data
  end

  def breadcrumb_json_ld(*crumbs)
    { "@context" => "https://schema.org", "@type" => "BreadcrumbList",
      "itemListElement" => crumbs.each_with_index.map { |(name, url), i| { "@type" => "ListItem", "position" => i + 1, "name" => name, "item" => url } } }
  end
end
