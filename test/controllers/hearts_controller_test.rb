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
end
