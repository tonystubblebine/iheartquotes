require "test_helper"

class HeartTest < ActiveSupport::TestCase
  test "creating a heart bumps the quote's score" do
    assert_difference -> { quotes(:dune).reload.score }, 1 do
      quotes(:dune).hearts.create!(session_id: "xyz")
    end
  end
end
