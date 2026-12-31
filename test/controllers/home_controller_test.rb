require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "shows categories and a short quote" do
    get root_url
    assert_response :success
    assert_select ".category_listing a", text: "fortune"
    assert_select "#quote"
  end
end
