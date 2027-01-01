require "test_helper"

class SearchTest < ActionDispatch::IntegrationTest
  test "the header has a search form and the API link moved to the footer" do
    get root_url
    assert_select "header form.site-search[action=?][method=get]", "/search"
    assert_select "header a[href='/api']", 0
    assert_select "footer a[href='/api']", "API"
    assert_select "header a[href='/quotes']", 0
    assert_select "header a[href='/tags']", 0
  end

  test "the Top and Categories pages are gone" do
    get "/quotes"
    assert_response :not_found
    get "/tags"
    assert_response :not_found
  end

  test "an exact category match comes first, then quotes" do
    Tag.create!(name: "best_seller")
    get search_url(q: "Best-Seller")
    assert_response :success
    assert_select "ul.search-categories a[href=?]", "/tags/best_seller"

    get search_url(q: "fortune")
    assert_select "ul.search-categories a[href=?]", tag_path("fortune"), /Fortune \(2\)/
  end

  test "categories are matched exactly, not by prefix" do
    get search_url(q: "fortun")
    assert_select "ul.search-categories", 0
  end

  test "quotes must contain the words in order" do
    get search_url(q: "rarely found")
    assert_select ".quote_box", 1
    assert_select ".quote_box", /Wisdom is rarely found/

    get search_url(q: "found rarely")
    assert_select ".quote_box", 0
    assert_select ".search-note", /No quotes or categories match/
  end

  test "matching is by whole words, ignoring case and punctuation, without stemming" do
    get search_url(q: "BEST SELLER")
    assert_select ".quote_box", 1

    get search_url(q: "wisdoms")
    assert_select ".quote_box", 0
  end

  test "results show the author or category and a permalink" do
    quotes(:dune).update!(author: "Frank Herbert")
    get search_url(q: "mind-killer")
    assert_select ".quote_box .meta a[href=?]", tag_path("dune"), "Frank Herbert"
    assert_select ".quote_box .meta a[href=?]", quote_path(quotes(:dune)), "Permalink"
  end

  test "best loved quotes first, and at most 100 quotes" do
    105.times { |i| Quote.create!(body: "Zebra number #{i} ran by", source: "zoo", score: i) }
    get search_url(q: "zebra")
    assert_select ".quote_box", 100
    assert_select ".search-note", /Showing the first 100/
    assert_select ".quote_box:first-child", /Zebra number 104 ran by/
  end

  test "short, empty and odd queries are handled" do
    get search_url
    assert_response :success
    assert_select ".search-note", /at least two characters/

    get search_url(q: "a")
    assert_select ".search-note", /at least two characters/

    [ "' OR 1=1 --", "\"; DROP TABLE quotes; --", "<script>alert(1)</script>", "!!!", "a" * 500 ].each do |q|
      get search_url(q: q)
      assert_response :success, q
    end
    assert_operator Quote.count, :>, 0
    get search_url(q: "<script>alert(1)</script>")
    assert_not_includes response.body, "<script>alert(1)"
  end

  test "a search that is too broad is cut off with a message" do
    original = Quote.method(:search)
    Quote.define_singleton_method(:search) { |*| raise ActiveRecord::QueryCanceled }
    get search_url(q: "the")
    assert_response :success
    assert_select ".search-note", /too broad/
  ensure
    Quote.define_singleton_method(:search, original)
  end
end
