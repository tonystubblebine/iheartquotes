require 'test_helper'

class TagsControllerTest < ActionController::TestCase
  def setup
    @controller = TagsController.new
    @request    = ActionController::TestRequest.new
    @response   = ActionController::TestResponse.new
  end

  # Replace this with your real tests.
  def test_show
    get :show, :name => tags(:first).name
    assert_response :success
  end
end
