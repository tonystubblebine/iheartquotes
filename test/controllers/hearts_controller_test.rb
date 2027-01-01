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

  test "the thank-you is a floating dialog, not a paragraph that pushes the page down" do
    post quote_hearts_url(quotes(:dune))
    follow_redirect!
    assert_select "dialog.thanks[open]", /Thanks for the love!/
    assert_select "dialog.thanks form[method=dialog] button", "Close"
    assert_select "main p.notice", 0
    assert_select "main dialog", 0, "the dialog is outside the page flow"
  end
end
