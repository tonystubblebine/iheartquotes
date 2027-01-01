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
end
