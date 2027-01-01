module Mcp
  # The protocol half of a Model Context Protocol server, over "streamable HTTP" with plain JSON
  # replies (no sessions, no streaming): JSON-RPC 2.0 messages in, JSON-RPC responses out.
  # https://modelcontextprotocol.io/specification
  class Server
    PROTOCOL_VERSIONS = %w[2025-06-18 2025-03-26 2024-11-05].freeze
    NAME = "iheartquotes".freeze
    VERSION = "1.0.0".freeze

    INSTRUCTIONS = <<~TEXT.squish.freeze
      Quotes from iheartquotes.com (about 800,000). Each result shows its source as given by the
      collection, which does not check quotes for accuracy, so do not describe a result as verified.
      Always keep the credit and link that come with a result. Quotes marked with a credit are from
      Wikiquote under CC BY-SA 4.0 and must be credited. Never invent a quote: if nothing matches,
      say so.
    TEXT

    def initialize(tools)
      @tools = tools
    end

    # One JSON-RPC message (a Hash) in; the response Hash out, or nil for a notification.
    def handle(message)
      return error(nil, -32600, "Invalid request") unless message.is_a?(Hash) && message["jsonrpc"] == "2.0"

      id = message["id"]
      method = message["method"]
      return nil if !message.key?("id") && method.to_s.start_with?("notifications/")
      return nil if method.nil? && message.key?("result") # a client's reply to us: nothing to do

      params = message["params"].is_a?(Hash) ? message["params"] : {}
      case method
      when "initialize" then result(id, initialize_result(params))
      when "ping" then result(id, {})
      when "tools/list" then result(id, { tools: @tools.list })
      when "tools/call" then call_tool(id, params)
      else error(id, -32601, "Method not found: #{method}")
      end
    end

    private

    def initialize_result(params)
      asked = params["protocolVersion"]
      { protocolVersion: PROTOCOL_VERSIONS.include?(asked) ? asked : PROTOCOL_VERSIONS.first,
        capabilities: { tools: { listChanged: false } },
        serverInfo: { name: NAME, title: "I Heart Quotes", version: VERSION },
        instructions: INSTRUCTIONS }
    end

    def call_tool(id, params)
      name = params["name"].to_s
      return error(id, -32602, "Unknown tool: #{name}") unless @tools.known?(name)

      arguments = params["arguments"].is_a?(Hash) ? params["arguments"] : {}
      result(id, @tools.call(name, arguments))
    end

    def result(id, result)
      { jsonrpc: "2.0", id: id, result: result }
    end

    def error(id, code, message)
      { jsonrpc: "2.0", id: id, error: { code: code, message: message } }
    end
  end
end
