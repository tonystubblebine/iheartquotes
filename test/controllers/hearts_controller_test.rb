require "test_helper"

class HeartsControllerTest < ActionDispatch::IntegrationTest
  test "hearting a quote bumps its score once per visitor" do
    quote = quotes(:dune)
    assert_difference -> { quote.reload.score }, 1 do
      post quote_hearts_url(quote)
      post quote_hearts_url(quote)
    end
    assert_redirected_to quote_path(quote)
  end

  test "the thank-you is a small bar with an x, positioned over the empty space, not a paragraph that pushes the page" do
    post quote_hearts_url(quotes(:dune))
    follow_redirect!
    assert_select "main > dialog.thanks[open]", /Thanks for the love!/
    assert_select "dialog.thanks form[method=dialog] button[aria-label=Dismiss]", "\u00D7"
    assert_select "p.notice", 0
    # It comes before the content in the markup but is absolutely positioned, so the quote box stays put.
    assert_select "main > dialog.thanks ~ article.featured"
  end

  test "a heart given on the permalink returns to the permalink" do
    post quote_hearts_url(quotes(:dune))
    assert_redirected_to quote_path(quotes(:dune))
  end

  test "a heart given on the home page keeps you on the home page, on the same quote" do
    get root_url(quote: quotes(:dune).slug)
    assert_select ".action-bar form input[name=from][value=home]"

    assert_difference -> { quotes(:dune).reload.score }, 1 do
      post quote_hearts_url(quotes(:dune)), params: { from: "home" }
    end
    assert_redirected_to root_path(quote: quotes(:dune).slug)
    follow_redirect!
    assert_select ".featured .quote-text", /Fear is the mind-killer/
    assert_select ".action-bar li:first-child", "\u2665 #{quotes(:dune).reload.score}"
    assert_select "main > dialog.thanks", /Thanks for the love!/
    assert_select "meta[name=robots][content='noindex, follow']"
  end

  test "only the home page is a valid place to return to" do
    post quote_hearts_url(quotes(:dune)), params: { from: "https://evil.example/" }
    assert_redirected_to quote_path(quotes(:dune))
  end
end
