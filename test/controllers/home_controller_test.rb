require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "shows categories and a short quote" do
    get root_url
    assert_response :success
    assert_select ".category_listing a", text: "fortune"
    assert_select "#quote"
    assert_select "meta[property='og:image'][content*='/assets/og-card']"
    assert_select "meta[property='og:title']"
  end

  test "?quote= shows that quote, and an unknown one falls back to a random quote" do
    get root_url(quote: quotes(:dune).slug)
    assert_select ".featured .quote-text", /Fear is the mind-killer/

    get root_url(quote: "no_such_quote")
    assert_response :success
    assert_select ".featured .quote-text"
  end

  test "the canonical URL of the home page ignores ?quote=" do
    get root_url(quote: quotes(:dune).slug)
    assert_select "link[rel=canonical][href=?]", "http://www.example.com/"
  end
end
