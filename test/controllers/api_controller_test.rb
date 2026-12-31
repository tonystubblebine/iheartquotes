require "test_helper"

class ApiControllerTest < ActionDispatch::IntegrationTest
  test "docs page" do
    get api_docs_url
    assert_response :success
    assert_select "a", text: "dune"
  end

  test "plain text by default, with source and permalink" do
    get "/api/1.0/random", params: { source: "dune" }
    assert_response :success
    assert_equal "text/plain", response.media_type
    assert_includes response.body, "Fear is the mind-killer."
    assert_includes response.body, "[dune] http://www.example.com/quotes/fear_is_the_mind_killer"
  end

  test "old v1 URLs and browser Accept headers still get text" do
    get "/api/v1/random", params: { source: "dune" }, headers: { "Accept" => "text/html" }
    assert_equal "text/plain", response.media_type
  end

  test "text options" do
    get "/api/1.0/random", params: { source: "dune", show_source: "false", show_permalink: "0" }
    assert_equal "I must not fear.\nFear is the mind-killer.\n", response.body
  end

  test "json" do
    get "/api/1.0/random.json", params: { source: "dune" }
    assert_response :success
    json = response.parsed_body
    assert_equal "I must not fear.\nFear is the mind-killer.", json["quote"]
    assert_equal "dune", json["source"]
    assert_equal [ "dune" ], json["tags"]
    assert_match %r{/quotes/fear_is_the_mind_killer\z}, json["link"]
  end

  test "format given as a query parameter" do
    get "/api/1.0/random", params: { source: "dune", format: "json" }
    assert_equal "application/json", response.media_type
  end

  test "js writes the quote into the page" do
    get "/api/1.0/random", params: { source: "dune", format: "js" }
    assert_response :success
    assert_equal "text/javascript", response.media_type
    assert_match(/\Adocument\.write\(".*mind-killer/, response.body)
  end

  test "html widget" do
    get "/api/1.0/random", params: { source: "dune", format: "html", width: "225", font_color: "#333" }
    assert_response :success
    assert_select ".widget a[target=_parent]"
    assert_select ".widget .brand img[src^=?]", "http://www.example.com/assets/logo"
    assert_includes response.body, "width: 225px"
    assert_includes response.body, "color: #333"
  end

  test "html widget refuses to inject CSS or markup via parameters" do
    get "/api/1.0/random", params: { source: "dune", format: "html", font_family: "x}</style><script>alert(1)</script>", font_color: "red;}body{display:none" }
    assert_not_includes response.body, "<script>"
    assert_not_includes response.body, "display:none"
  end

  test "quote text is escaped in the html and js formats" do
    Quote.create!(body: "<b onmouseover=x>hi</b>", source: "evil", slug: "evil_one").tag_list = "evil"
    Quote.find_by(slug: "evil_one").save!
    %w[html js].each do |format|
      get "/api/1.0/random", params: { source: "evil", format: format }
      assert_not_includes response.body, "<b onmouseover", "#{format} format"
    end
  end

  test "size filters" do
    get "/api/1.0/random.json", params: { min_lines: 4 }
    assert_equal "a_long_one", response.parsed_body["link"].split("/").last
  end

  test "no match is a 404" do
    get "/api/1.0/random", params: { source: "nonexistent" }
    assert_response :not_found
  end
end
