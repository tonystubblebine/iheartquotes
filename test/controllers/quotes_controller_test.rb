require "test_helper"

class QuotesControllerTest < ActionDispatch::IntegrationTest
  test "show by slug" do
    get quote_url(quotes(:wisdom))
    assert_response :success
    assert_select "#quote", /Wisdom is rarely found/
    assert_select "title", /Wisdom is rarely/
    assert_select ".tags a", 2
  end

  test "show by legacy numeric id redirects to the slug" do
    get "/quotes/#{quotes(:wisdom).id}"
    assert_redirected_to quote_path(quotes(:wisdom))
    assert_response :moved_permanently
  end

  test "unknown quote is a 404" do
    get "/quotes/nope"
    assert_response :not_found
  end

  test "curly quotes are applied to fully quoted quotes" do
    get quote_url(quotes(:quoted))
    assert_includes response.body, "&ldquo;To be, or not to be.&rdquo;"
    assert_select ".attribution", "\u2014 Hamlet"
  end

  test "quote text is escaped" do
    quote = Quote.create!(body: "<script>alert(1)</script>", source: "fortune")
    get quote_url(quote)
    assert_not_includes response.body, "<script>alert(1)"
  end

  test "show offers a next quote within the tag" do
    first, second = [ quotes(:wisdom), quotes(:long) ].sort_by(&:id)
    get quote_url(first, tag: "fortune")
    assert_select ".navigation_bar a[href=?]", quote_path(second, tag: "fortune")
  end

  test "show lists similar quotes once embeddings exist" do
    get quote_url(quotes(:wisdom))
    assert_select ".similar", 0

    v = ->(tilt) { Array.new(512, 0.0).tap { |a| a[0] = 1.0; a[1] = tilt } }
    quotes(:wisdom).update_columns(embedding: v.(0.0))
    quotes(:dune).update_columns(embedding: v.(0.1))
    get quote_url(quotes(:wisdom))
    assert_select "h2", "More like this"
    assert_select ".similar .quote_box", 1
    assert_select ".similar", /Fear is the mind-killer/
  end

  test "random redirects to a quote in the tag" do
    get random_quote_url(tag: "dune")
    assert_redirected_to quote_path(quotes(:dune), tag: "dune")
  end

  test "random with no matches goes home" do
    get random_quote_url(tag: "nonexistent")
    assert_redirected_to root_path
  end

  test "index lists top quotes by score" do
    get quotes_url
    assert_response :success
    assert_select ".quote_box", 4
    assert_select ".quote_box:first-child", /Wisdom/
  end

  test "legacy fortune URLs redirect" do
    get "/fortune/show/wisdom_is_rarely_found_on_the_best_seller_list"
    assert_redirected_to "/quotes/wisdom_is_rarely_found_on_the_best_seller_list"
    get "/fortune/rand/dune"
    assert_redirected_to "/quotes/random/dune"
    get "/fortune/rand"
    assert_redirected_to "/quotes/random"
    get "/fortune"
    assert_redirected_to "/"
  end
end
