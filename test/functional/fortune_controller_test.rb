require 'test_helper'

class FortuneControllerTest < ActionController::TestCase
  def setup
    @controller = FortuneController.new
    @request    = ActionController::TestRequest.new
    @response   = ActionController::TestResponse.new
  end

  # Replace this with your real tests.
  def test_get_index
    get :index

    assert_response :success
  end
end
