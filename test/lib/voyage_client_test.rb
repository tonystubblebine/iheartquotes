require "test_helper"

class VoyageClientTest < ActiveSupport::TestCase
  def ok(body)
    Net::HTTPOK.new("1.1", "200", "OK").tap { |r| r.define_singleton_method(:body) { body.to_json } }
  end

  def failure(klass, code)
    klass.new("1.1", code, "x").tap { |r| r.define_singleton_method(:body) { "nope" } }
  end

  test "requires an api key" do
    assert_raises(VoyageClient::Error) { VoyageClient.new(api_key: nil) }
  end

  # Replaces the client's HTTP call (and sleeping) with a block, no mocking library needed.
  def stub_post(client, &block)
    client.define_singleton_method(:post) { |payload| block.call(payload) }
    client.define_singleton_method(:sleep) { |_| }
  end

  test "returns vectors in input order" do
    client = VoyageClient.new(api_key: "k")
    payload = nil
    stub_post(client) do |p|
      payload = p
      ok(data: [ { index: 1, embedding: [ 2.0 ] }, { index: 0, embedding: [ 1.0 ] } ])
    end

    assert_equal [ [ 1.0 ], [ 2.0 ] ], client.embed(%w[a b], input_type: "query")
    assert_equal %w[a b], payload[:input]
    assert_equal "query", payload[:input_type]
    assert_equal "voyage-4-lite", payload[:model]
    assert_equal 256, payload[:output_dimension]
  end

  test "splits large inputs into batches" do
    client = VoyageClient.new(api_key: "k")
    sizes = []
    stub_post(client) do |p|
      sizes << p[:input].size
      ok(data: p[:input].each_index.map { |i| { index: i, embedding: [ 0.0 ] } })
    end

    assert_equal 300, client.embed(Array.new(300, "x")).size
    assert_equal [ 128, 128, 44 ], sizes
  end

  test "retries rate limits and server errors" do
    client = VoyageClient.new(api_key: "k")
    responses = [ failure(Net::HTTPTooManyRequests, "429"), failure(Net::HTTPBadGateway, "502"), ok(data: [ { index: 0, embedding: [ 1.0 ] } ]) ]
    stub_post(client) { |_| responses.shift }

    assert_equal [ [ 1.0 ] ], client.embed([ "a" ])
    assert_empty responses
  end

  test "does not retry client errors" do
    client = VoyageClient.new(api_key: "k")
    calls = 0
    stub_post(client) { |_| calls += 1; failure(Net::HTTPUnauthorized, "401") }

    assert_raises(VoyageClient::Error) { client.embed([ "a" ]) }
    assert_equal 1, calls
  end
end
