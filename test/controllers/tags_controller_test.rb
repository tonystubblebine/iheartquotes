require "test_helper"

class TagsControllerTest < ActionDispatch::IntegrationTest
  test "show lists the tag's quotes and related tags" do
    get tag_url("fortune")
    assert_response :success
    assert_select "h1", "Fortune quotes"
    assert_select ".quote_box", 2
    assert_select ".related a", "misc stuff"
  end

  test "unknown tag is a 404" do
    get tag_url("nope")
    assert_response :not_found
  end

  test "a category's own page does not repeat its name on every quote, but still names other sources" do
    Quote.where(source: "fortune").update_all(author: "Some Author")
    Tagging.create!(quote: quotes(:dune), tag: tags(:fortune))   # a quote from another source, listed here too

    get tag_url("fortune")
    assert_select ".quote_box", 3
    assert_select ".quote_box .meta a[href=?]", tag_path("fortune"), 0
    assert_select ".quote_box .meta a", text: "Some Author", count: 0
    assert_select ".quote_box .meta a[href=?]", tag_path("dune"), 1
    assert_select ".quote_box .meta a[href=?]", quote_path(quotes(:wisdom)), "Permalink"
  end
end
