require "test_helper"

class McpControllerTest < ActionDispatch::IntegrationTest
  def rpc(method, params = nil, id: 1)
    body = { jsonrpc: "2.0", id: id, method: method }
    body[:params] = params if params
    post "/mcp", params: body.to_json, headers: { "Content-Type" => "application/json" }
    response.parsed_body if response.body.present?
  end

  def call_tool(name, arguments = {})
    rpc("tools/call", { name: name, arguments: arguments })["result"]
  end

  test "initialize agrees a protocol version and describes the server" do
    result = rpc("initialize", { protocolVersion: "2025-03-26", capabilities: {}, clientInfo: { name: "t", version: "1" } })["result"]
    assert_equal "2025-03-26", result["protocolVersion"]
    assert_equal "iheartquotes", result["serverInfo"]["name"]
    assert result["capabilities"].key?("tools")
    assert_match(/not check quotes for accuracy/, result["instructions"])
  end

  test "an unknown protocol version gets the newest we speak" do
    assert_equal "2025-06-18", rpc("initialize", { protocolVersion: "1999-01-01" })["result"]["protocolVersion"]
  end

  test "notifications get 202 and no body" do
    post "/mcp", params: { jsonrpc: "2.0", method: "notifications/initialized" }.to_json, headers: { "Content-Type" => "application/json" }
    assert_response :accepted
    assert response.body.blank?
  end

  test "tools/list names every tool and never claims verification" do
    tools = rpc("tools/list")["result"]["tools"]
    assert_equal %w[find_categories find_quotes_by_meaning get_quote quotes_by_category random_quote related_quotes search_quotes writing_prompt], tools.map { |t| t["name"] }.sort
    tools.each do |tool|
      assert_equal "object", tool["inputSchema"]["type"]
      assert_no_match(/verified|authentic/i, tool["description"])
    end
  end

  test "batches get a batch of replies" do
    post "/mcp", params: [ { jsonrpc: "2.0", id: 1, method: "ping" }, { jsonrpc: "2.0", id: 2, method: "ping" } ].to_json,
                 headers: { "Content-Type" => "application/json" }
    assert_equal [ 1, 2 ], response.parsed_body.map { |r| r["id"] }
  end

  test "bad JSON, unknown methods and unknown tools are protocol errors" do
    post "/mcp", params: "{nope", headers: { "Content-Type" => "application/json" }
    assert_response :bad_request
    assert_equal(-32700, response.parsed_body["error"]["code"])
    assert_equal(-32601, rpc("nope")["error"]["code"])
    assert_equal(-32602, rpc("tools/call", { name: "nope" })["error"]["code"])
  end

  test "GET is not allowed, OPTIONS answers CORS" do
    get "/mcp"
    assert_response :method_not_allowed
    options "/mcp"
    assert_response :no_content
    assert_equal "*", response.headers["Access-Control-Allow-Origin"]
  end

  test "search_quotes returns the quote with its link" do
    result = call_tool("search_quotes", phrase: "mind-killer")
    item = result["structuredContent"]["quotes"].first
    assert_equal "fear_is_the_mind_killer", item["id"]
    assert_equal "http://www.example.com/quotes/fear_is_the_mind_killer", item["url"]
    assert_includes result["content"].first["text"], "Fear is the mind-killer."
  end

  test "search_quotes says when nothing matches" do
    result = call_tool("search_quotes", phrase: "zzzqqq nothing")
    assert_empty result["structuredContent"]["quotes"]
    assert_match(/No quote in the collection/, result["content"].first["text"])
  end

  test "a missing argument is a tool error the model can read" do
    result = call_tool("search_quotes", {})
    assert result["isError"]
    assert_match(/Missing phrase/, result["content"].first["text"])
  end

  test "citations and Wikiquote credit travel with the quote" do
    quote = Quote.create!(body: "A cited line about persistence.", source: "someone", author: "Someone",
                          citation_title: "A Book", citation_url: "https://example.com/book",
                          attribution_name: "Wikiquote", attribution_url: "https://en.wikiquote.org/wiki/Someone")
    item = call_tool("get_quote", id: quote.slug)["structuredContent"]["quotes"].first
    assert_equal({ "title" => "A Book", "url" => "https://example.com/book" }, item["source"])
    assert_equal "CC BY-SA 4.0", item["credit"]["license"]
    assert_equal "Wikiquote", item["credit"]["name"]
    text = call_tool("get_quote", id: quote.slug)["content"].first["text"]
    assert_match(/Source as given: A Book/, text)
    assert_match(/Credit: Wikiquote .* CC BY-SA 4.0/, text)
  end

  test "get_quote with an unknown id is a tool error" do
    assert call_tool("get_quote", id: "nope")["isError"]
  end

  test "random_quote, with and without a category" do
    assert call_tool("random_quote")["structuredContent"]["quotes"].one?
    assert_equal "fear_is_the_mind_killer", call_tool("random_quote", category: "dune")["structuredContent"]["quotes"].first["id"]
    assert_match(/find_categories/, call_tool("random_quote", category: "no such thing")["content"].first["text"])
  end

  test "quotes_by_category and find_categories" do
    result = call_tool("quotes_by_category", category: "Dune")["structuredContent"]
    assert_equal "dune", result["category"]
    assert_equal 1, result["total"]
    found = call_tool("find_categories", query: "dun")["structuredContent"]["categories"]
    assert_equal "dune", found.first["name"]
    assert_equal 1, found.first["quotes"]
  end

  test "writing_prompt returns the quote and prompts" do
    result = call_tool("writing_prompt", id: "fear_is_the_mind_killer")["structuredContent"]
    assert_equal 3, result["prompts"].size
    assert_equal "fear_is_the_mind_killer", result["quotes"].first["id"]
  end

  test "related_quotes explains an empty answer" do
    result = call_tool("related_quotes", id: "fear_is_the_mind_killer")
    assert_empty result["structuredContent"]["quotes"]
    assert_match(/No related quotes/, result["content"].first["text"])
  end

  test "the text of a search is not written to the log" do
    io = StringIO.new
    old = Rails.logger
    Rails.logger = ActiveSupport::Logger.new(io)
    call_tool("find_quotes_by_meaning", text: "my very private worry")
    assert_no_match(/very private worry/, io.string)
  ensure
    Rails.logger = old
  end
end
