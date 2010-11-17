require File.dirname(__FILE__) + '/../test_helper'
require 'api_controller'

# Re-raise errors caught by the controller.
class APIController; def rescue_action(e) raise e end; end

class APIControllerTest < Test::Unit::TestCase
  def setup
    @controller = APIController.new
    @request    = ActionController::TestRequest.new
    @response   = ActionController::TestResponse.new
  end

  # Replace this with your real tests.
  def test_truth
    assert true
  end
end
