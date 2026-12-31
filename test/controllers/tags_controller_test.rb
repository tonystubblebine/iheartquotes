require "test_helper"

class TagsControllerTest < ActionDispatch::IntegrationTest
  test "index" do
    get tags_url
    assert_response :success
    assert_select "a", text: "misc stuff"
  end

  test "show lists the tag's quotes and related tags" do
    get tag_url("fortune")
    assert_response :success
    assert_select "h1", "fortune quotes"
    assert_select ".quote_box", 2
    assert_select ".related a", "misc stuff"
  end

  test "unknown tag is a 404" do
    get tag_url("nope")
    assert_response :not_found
  end
end
