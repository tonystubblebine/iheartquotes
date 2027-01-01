require "test_helper"

class CanonicalHostTest < ActionDispatch::IntegrationTest
  setup do
    @original = Rails.configuration.x.canonical_host
    Rails.configuration.x.canonical_host = "iheartquotes.com"
  end

  teardown { Rails.configuration.x.canonical_host = @original }

  test "other hostnames redirect to the canonical one, keeping path and query" do
    host! "iheartquotes.fly.dev"
    get "/tags/fortune?page=2"
    assert_redirected_to "https://iheartquotes.com/tags/fortune?page=2"
    assert_response :moved_permanently

    host! "www.iheartquotes.com"
    get "/quotes/#{quotes(:wisdom).slug}?tag=fortune"
    assert_redirected_to "https://iheartquotes.com/quotes/#{quotes(:wisdom).slug}?tag=fortune"
  end

  test "the canonical host is served, with canonical and Open Graph URLs" do
    host! "iheartquotes.com"
    get quote_path(quotes(:wisdom), tag: "fortune")
    assert_response :success
    url = "https://iheartquotes.com/quotes/#{quotes(:wisdom).slug}"
    # the ?tag= parameter is left out of the canonical URL
    assert_select "link[rel=canonical][href=?]", url
    assert_select "meta[property='og:url'][content=?]", url
    assert_select "meta[property='og:image'][content^=?]", "https://iheartquotes.com/assets/og-card"
  end

  test "category pages have a canonical URL without query parameters" do
    host! "iheartquotes.com"
    get "/tags/fortune"
    assert_select "link[rel=canonical][href=?]", "https://iheartquotes.com/tags/fortune"
  end

  test "the API redirects other hostnames too" do
    host! "www.iheartquotes.com"
    get "/api/1.0/random", params: { source: "dune", max_lines: 3 }
    assert_redirected_to "https://iheartquotes.com/api/1.0/random?source=dune&max_lines=3"
    assert_response :moved_permanently

    host! "iheartquotes.fly.dev"
    get "/api/1.0/random.json"
    assert_redirected_to "https://iheartquotes.com/api/1.0/random.json"

    get "/api"
    assert_redirected_to "https://iheartquotes.com/api"
  end

  test "the API on the canonical host links to canonical URLs" do
    host! "iheartquotes.com"
    get "/api/1.0/random", params: { source: "dune" }
    assert_response :success
    assert_includes response.body, "[dune] https://iheartquotes.com/quotes/fear_is_the_mind_killer"

    get "/api/1.0/random.json", params: { source: "dune" }
    assert_equal "https://iheartquotes.com/quotes/fear_is_the_mind_killer", response.parsed_body["link"]
  end

  test "the API widget uses canonical URLs for its links and logo" do
    host! "iheartquotes.com"
    get "/api/1.0/random", params: { source: "dune", format: "html" }
    assert_response :success
    assert_select ".brand[href=?]", "https://iheartquotes.com/"
    assert_select ".brand img[src^=?]", "https://iheartquotes.com/assets/logo"
  end

  test "the health check works from any hostname" do
    host! "10.0.0.1"
    get "/up"
    assert_response :success
  end

  test "nothing redirects when no canonical host is configured" do
    Rails.configuration.x.canonical_host = nil
    host! "iheartquotes.fly.dev"
    get "/tags/fortune"
    assert_response :success
  end
end
