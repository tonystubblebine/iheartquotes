require "test_helper"

class McpMeaningTest < ActiveSupport::TestCase
  setup do
    @original_limit = Rails.configuration.x.embedding_limit_per_day
    Rails.configuration.x.embedding_limit_per_day = 2
    @calls = []
    @tools = Mcp::Tools.new(base_url: "https://iheartquotes.com", embedder: ->(text) { @calls << text; Array.new(256) { 0.1 } })
  end

  teardown { Rails.configuration.x.embedding_limit_per_day = @original_limit }

  test "the daily cap is shared and counted, then the tool falls back to words" do
    2.times { |i| @tools.call("find_quotes_by_meaning", { "text" => "courage number #{i}" }) }
    assert_equal 2, @calls.size
    assert_equal 2, EmbeddingUsage.used_today

    result = @tools.call("find_quotes_by_meaning", { "text" => "something about wisdom bestseller" })
    assert_equal 2, @calls.size, "no embedding is computed once the cap is reached"
    assert_match(/limit for search by meaning has been reached/, result[:structuredContent][:note])
    assert_equal "wisdom_is_rarely_found_on_the_best_seller_list", result[:structuredContent][:quotes].first[:id]
  end

  test "the text is cut to 300 characters before it is sent out" do
    @tools.call("find_quotes_by_meaning", { "text" => "x" * 1000 })
    assert_equal 300, @calls.first.length
  end

  test "a failed embedding is refunded" do
    failing = Mcp::Tools.new(base_url: "https://iheartquotes.com", embedder: ->(_) { raise VoyageClient::Error, "down" })
    result = failing.call("find_quotes_by_meaning", { "text" => "courage" })
    assert_equal 0, EmbeddingUsage.used_today
    assert_match(/failed/, result[:structuredContent][:note])
  end

  test "a limit of zero never embeds" do
    Rails.configuration.x.embedding_limit_per_day = 0
    @tools.call("find_quotes_by_meaning", { "text" => "courage" })
    assert_empty @calls
  end

  test "EmbeddingUsage.spend! stops at the limit" do
    assert EmbeddingUsage.spend!
    assert EmbeddingUsage.spend!
    assert_not EmbeddingUsage.spend!
    assert_equal 2, EmbeddingUsage.used_today
  end
end
