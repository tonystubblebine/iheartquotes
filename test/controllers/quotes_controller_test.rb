require "test_helper"

class QuotesControllerTest < ActionDispatch::IntegrationTest
  test "show by slug" do
    get quote_url(quotes(:wisdom))
    assert_response :success
    assert_select "#quote", /Wisdom is rarely found/
    assert_select "title", /Wisdom is rarely/
    assert_select ".tags", 0, "no category pills on a permalink"
  end

  test "show displays the citation, linked, when a quote has one" do
    get quote_url(quotes(:wisdom))
    assert_select ".citation", 0

    quotes(:wisdom).update!(citation_title: "The State of Medium", citation_url: "https://medium.com/p/f633e21a172a")
    get quote_url(quotes(:wisdom))
    assert_select ".citation", /From The State of Medium/
    assert_select ".citation a[href=?][rel=noopener]", "https://medium.com/p/f633e21a172a", "The State of Medium"
  end

  test "a citation with only a url links to its host, and only a title is plain text" do
    quotes(:wisdom).update!(citation_url: "https://medium.com/p/abc")
    get quote_url(quotes(:wisdom))
    assert_select ".citation a", "medium.com"

    quotes(:wisdom).update!(citation_url: nil, citation_title: "A post")
    get quote_url(quotes(:wisdom))
    assert_select ".citation", /From A post/
    assert_select ".citation a", 0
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
    assert_select ".action-bar a[href=?]", quote_path(second, tag: "fortune")
  end

  test "show lists similar quotes once embeddings exist" do
    get quote_url(quotes(:wisdom))
    assert_select ".similar", 0

    v = ->(tilt) { Array.new(256, 0.0).tap { |a| a[0] = 1.0; a[1] = tilt } }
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

  test "legacy fortune URLs redirect" do
    get "/fortune/show/wisdom_is_rarely_found_on_the_best_seller_list"
    assert_redirected_to "/quotes/wisdom_is_rarely_found_on_the_best_seller_list"
    get "/fortune/rand/dune"
    assert_redirected_to "/quotes/random/dune"
    get "/fortune/rand"
    assert_redirected_to "/quotes/random"
    get "/fortune"
    assert_redirected_to "/"
    get "/fortune/list"
    assert_redirected_to "/"
  end

  test "a quote credited to Wikiquote shows a small credit line under the quote card" do
    get quote_url(quotes(:wisdom))
    assert_select ".license-note", 0

    quotes(:wisdom).update!(attribution_name: "Wikiquote: Some Author", attribution_url: "https://en.wikiquote.org/wiki/Some_Author")
    get quote_url(quotes(:wisdom))
    assert_select ".featured .quote-card + .license-note", /\ACredit\s+Wikiquote: Some Author,\s+CC Attribution-ShareAlike 4\.0\s*\z/
    assert_select ".license-note a[href=?][rel=noopener]", "https://en.wikiquote.org/wiki/Some_Author", "Wikiquote: Some Author"
    assert_select ".license-note a[href=?]", "https://creativecommons.org/licenses/by-sa/4.0/", "CC Attribution-ShareAlike 4.0"
  end

  test "the action bar is hearts, all, next and random, with no Random quote button or category pill" do
    first, second = [ quotes(:wisdom), quotes(:long) ].sort_by(&:id)
    get quote_url(first, tag: "fortune")
    assert_select "a.button", 0
    assert_select ".quote-actions", 0
    assert_select ".featured .quote-card .action-bar", 1, "the action bar is inside the quote box"
    items = css_select(".action-bar li").map { |li| li.text.squish }
    assert_equal [ "\u2665 #{first.score}", "all fortune", "next fortune", "random" ], items
    assert_select ".action-bar form[action=?] button.heart-link", quote_hearts_path(first)
    assert_select ".action-bar a[href=?]", tag_path("fortune"), "all fortune"
    assert_select ".action-bar a[href=?]", random_quote_path(tag: "fortune"), "random"

    get quote_url(second, tag: "fortune")
    assert_equal [ "\u2665 #{second.score}", "all fortune", "random" ], css_select(".action-bar li").map { |li| li.text.squish }, "no next link at the end"
  end

  test "the home page's quote box has the same action bar, plus a permalink, and any-quote random" do
    get root_url
    assert_select "a.button", 0
    assert_select ".tags", 0
    assert_select ".featured .quote-card .action-bar", 1
    items = css_select(".action-bar li").map { |li| li.text.squish }
    assert_match(/\A\u2665 \d+\z/, items.first)
    assert_equal "random", items.find { |i| i == "random" }
    assert_equal "permalink", items.last
    assert_select ".action-bar a[href=?]", random_quote_path, "random"
    assert_select ".action-bar a[href^='/quotes/']", /permalink/
  end
end
