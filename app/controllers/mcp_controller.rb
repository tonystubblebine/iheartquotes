# The MCP (Model Context Protocol) endpoint: POST JSON-RPC messages to /mcp. Stateless, no key.
class McpController < ApplicationController
  skip_forgery_protection
  before_action :allow_any_origin

  rate_limit to: 120, within: 1.minute, only: :create,
             with: -> { render json: { jsonrpc: "2.0", id: nil, error: { code: -32000, message: "Rate limit: 120 requests a minute. Try again shortly." } }, status: :too_many_requests }

  def create
    messages = JSON.parse(request.raw_post)
    tools = Mcp::Tools.new(base_url: canonical_base, ip: request.remote_ip)
    server = Mcp::Server.new(tools)
    replies = Array.wrap(messages).filter_map { |message| server.handle(message) }
    return head(:accepted) if replies.empty?

    render json: messages.is_a?(Array) ? replies : replies.first
  rescue JSON::ParserError
    render json: { jsonrpc: "2.0", id: nil, error: { code: -32700, message: "Parse error" } }, status: :bad_request
  end

  def preflight
    response.headers["Access-Control-Allow-Methods"] = "POST, OPTIONS"
    response.headers["Access-Control-Allow-Headers"] = "Content-Type, Accept, Mcp-Protocol-Version, Mcp-Session-Id, Authorization"
    head :no_content
  end

  # This server only answers POSTs: no event stream to open, no session to close.
  def unsupported
    response.headers["Allow"] = "POST, OPTIONS"
    head :method_not_allowed
  end

  private

  # Public and read-only, so browser-based clients may call it from anywhere.
  def allow_any_origin
    response.headers["Access-Control-Allow-Origin"] = "*"
  end
end
