require "test_helper"

class SeoTest < ActionDispatch::IntegrationTest
  setup do
    @original_min = Rails.configuration.x.min_indexable_tag_quotes
  end

  teardown { Rails.configuration.x.min_indexable_tag_quotes = @original_min }

  test "home page has a fixed title, not the random featured quote" do
    get root_url
    assert_select "title", "Quotes, fortunes, anecdotes and quips · I ♥ Quotes"
    assert_select "meta[name=robots][content='index, follow']"
    assert_select "meta[name=description][content*='collection of quotes']"
  end

  test "quote page title and description include the quote and its author" do
    quotes(:wisdom).update!(author: "Some Author")
    get quote_url(quotes(:wisdom))
    assert_select "title", /\A“Wisdom is rarely found on the best-seller list\.” — Some Author · I ♥ Quotes\z/
    assert_select "meta[name=description][content*='Some Author']"
    assert_select "h1.sr-only", "Quote by Some Author"
    assert_select "meta[name=robots][content='index, follow']"
  end

  test "a quote that already carries quotation marks is not wrapped in a second pair in the title or description" do
    quotes(:wisdom).update_columns(body: "\"Wisdom is rarely found on the best-seller list.\"\n")
    get quote_url(quotes(:wisdom))
    assert_select "title", "\u201CWisdom is rarely found on the best-seller list.\u201D \u00B7 I \u2665 Quotes"
    assert_select "meta[name=description][content^=?]", "\u201CWisdom is rarely found on the best-seller list.\u201D"
    assert_select "meta[property='og:title'][content=?]", "\u201CWisdom is rarely found on the best-seller list.\u201D"
  end

  test "Wikiquote quotes are indexable too" do
    quotes(:wisdom).update!(attribution_name: "Wikiquote: X", attribution_url: "https://en.wikiquote.org/wiki/X")
    get quote_url(quotes(:wisdom))
    assert_select "meta[name=robots][content='index, follow']"
  end

  test "quote page has Quotation and breadcrumb structured data" do
    quotes(:wisdom).update!(author: "Some Author", citation_title: "A Book", citation_url: "https://example.org/book",
                            attribution_name: "Wikiquote: X", attribution_url: "https://en.wikiquote.org/wiki/X")
    get quote_url(quotes(:wisdom))
    blocks = css_select("script[type='application/ld+json']").map { |s| JSON.parse(s.text) }
    quotation = blocks.find { |b| b["@type"] == "Quotation" }
    assert_equal "Wisdom is rarely found on the best-seller list.", quotation["text"]
    assert_equal "Some Author", quotation.dig("author", "name")
    assert_equal "A Book", quotation.dig("isPartOf", "name")
    assert_equal "https://creativecommons.org/licenses/by-sa/4.0/", quotation["license"]
    crumbs = blocks.find { |b| b["@type"] == "BreadcrumbList" }
    assert_equal [ "Home", "Some Author", "Quote" ], crumbs["itemListElement"].map { |i| i["name"] }
  end

  test "structured data cannot break out of its script tag" do
    quotes(:wisdom).update!(citation_title: "</script><script>alert(1)</script>")
    get quote_url(quotes(:wisdom))
    assert_not_includes response.body, "</script><script>alert(1)"
  end

  test "category page: author heading, count in the title, and the thin-page rule" do
    Quote.where(source: "fortune").update_all(author: "Some Author")
    Rails.configuration.x.min_indexable_tag_quotes = 2
    get tag_url("fortune")
    assert_select "h1", "Quotes by Some Author"
    assert_select "title", "Quotes by Some Author (2) · I ♥ Quotes"
    assert_select "meta[name=robots][content='index, follow']"
    assert_select ".tag-intro", /2 quotes by Some Author/
    blocks = css_select("script[type='application/ld+json']").map { |s| JSON.parse(s.text) }
    assert_equal 2, blocks.find { |b| b["@type"] == "CollectionPage" }["numberOfItems"]

    Rails.configuration.x.min_indexable_tag_quotes = 3
    get tag_url("fortune")
    assert_select "meta[name=robots][content='noindex, follow']"
  end

  test "later pages of a category are noindex" do
    get tag_url("fortune", page: 2)
    assert_select "meta[name=robots][content='noindex, follow']"
  end

  test "search results are noindex" do
    get search_url(q: "wisdom")
    assert_select "meta[name=robots][content='noindex, follow']"
  end

  test "robots.txt points at the sitemap and blocks redirect-only paths" do
    body = File.read(Rails.root.join("public/robots.txt"))
    assert_includes body, "Sitemap: https://iheartquotes.com/sitemap.xml"
    assert_includes body, "Disallow: /quotes/random"
    assert_includes body, "Disallow: /search"
  end
end

class SitemapsTest < ActionDispatch::IntegrationTest
  setup do
    @original_min = Rails.configuration.x.min_indexable_tag_quotes
    Rails.configuration.x.min_indexable_tag_quotes = 1
  end

  teardown { Rails.configuration.x.min_indexable_tag_quotes = @original_min }

  test "the index lists the static, tag and quote files" do
    get "/sitemap.xml"
    assert_response :success
    assert_equal "application/xml", response.media_type
    locs = Nokogiri::XML(response.body).remove_namespaces!.xpath("//sitemap/loc").map(&:text)
    assert_equal [ "http://www.example.com/sitemaps/pages/1.xml", "http://www.example.com/sitemaps/tags/1.xml",
                   "http://www.example.com/sitemaps/quotes/1.xml" ], locs
  end

  test "the quote file lists every quote, Wikiquote ones included, with lastmod" do
    quotes(:wisdom).update!(attribution_name: "Wikiquote: X")
    get "/sitemaps/quotes/1.xml"
    doc = Nokogiri::XML(response.body).remove_namespaces!
    locs = doc.xpath("//url/loc").map(&:text)
    assert_equal Quote.count, locs.size
    assert_includes locs, "http://www.example.com/quotes/#{quotes(:wisdom).slug}"
    assert doc.at_xpath("//url/lastmod").text.match?(/\A\d{4}-\d\d-\d\dT/)
  end

  test "the tag file lists categories with enough quotes, and only those" do
    Rails.configuration.x.min_indexable_tag_quotes = 2
    get "/sitemaps/tags/1.xml"
    locs = Nokogiri::XML(response.body).remove_namespaces!.xpath("//url/loc").map(&:text)
    assert_equal [ "http://www.example.com/tags/fortune" ], locs
  end

  test "the pages file lists the main pages" do
    get "/sitemaps/pages/1.xml"
    locs = Nokogiri::XML(response.body).remove_namespaces!.xpath("//url/loc").map(&:text)
    assert_includes locs, "http://www.example.com/"
    assert_includes locs, "http://www.example.com/api"
  end

  test "pages past the end are 404" do
    get "/sitemaps/quotes/9.xml"
    assert_response :not_found
    get "/sitemaps/nonsense/1.xml"
    assert_response :not_found
  end

  test "sitemaps use the canonical host in production" do
    original = Rails.configuration.x.canonical_host
    Rails.configuration.x.canonical_host = "iheartquotes.com"
    host! "iheartquotes.com"
    get "/sitemaps/pages/1.xml"
    assert_includes response.body, "<loc>https://iheartquotes.com/</loc>"
  ensure
    Rails.configuration.x.canonical_host = original
  end
end

class SeoQuotedTextTest < ActionView::TestCase
  include SeoHelper

  test "marks that wrap a quotation are removed" do
    assert_equal "To be, or not to be.", unquoted("\"To be, or not to be.\"")
    assert_equal "To be, or not to be.", unquoted("\u201CTo be, or not to be.\u201D")
    assert_equal "Hello there", unquoted("  \u201CHello\n there\u201D ")
    assert_equal "Live and let live.", unquoted("'Live and let live.'")
    assert_equal "Live and let live.", unquoted("\u2018Live and let live.\u2019")
  end

  test "an unclosed opening mark or an unopened closing mark is removed" do
    assert_equal "But where shall wisdom be found? And where is the place of understanding?",
                 unquoted("\"But where shall wisdom be found? And where is the place of understanding?")
    assert_equal "and that was the end of it.", unquoted("and that was the end of it.\"")
  end

  test "quotations inside the text are left alone" do
    assert_equal "He said \"hello\" to me.", unquoted("He said \"hello\" to me.")
    assert_equal "\"a\" said \"b\"", unquoted("\"a\" said \"b\"")
    assert_equal "She said \u201Cstop\u201D.", unquoted("She said \u201Cstop\u201D.")
  end

  test "apostrophes are not quotation marks" do
    assert_equal "Don't stop 'til you get enough", unquoted("Don't stop 'til you get enough")
    assert_equal "'Tis the season, isn't it", unquoted("'Tis the season, isn't it")
  end
end
