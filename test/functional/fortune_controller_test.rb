require File.dirname(__FILE__) + '/../test_helper'
require 'fortune_controller'

# Re-raise errors caught by the controller.
class FortuneController; def rescue_action(e) raise e end; end

class FortuneControllerTest < Test::Unit::TestCase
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
