require "net/http"
require "json"

# A minimal client for the Voyage AI embeddings API (https://docs.voyageai.com).
# Needs VOYAGE_API_KEY in the environment.
class VoyageClient
  class Error < StandardError; end

  URL = URI("https://api.voyageai.com/v1/embeddings")
  MODEL = "voyage-4-lite"
  # Matryoshka output size; must match the quotes.embedding column (halfvec).
  DIMENSIONS = 256
  MAX_BATCH = 128
  MAX_ATTEMPTS = 6

  def initialize(api_key: ENV["VOYAGE_API_KEY"], model: MODEL, dimensions: DIMENSIONS)
    @api_key = api_key.presence or raise Error, "VOYAGE_API_KEY is not set"
    @model = model
    @dimensions = dimensions
  end

  attr_reader :model, :dimensions

  # Embeds texts, returning one vector (array of floats) per text, in order.
  # Use input_type "document" for text being stored, "query" for a search phrase.
  def embed(texts, input_type: "document")
    texts.each_slice(MAX_BATCH).flat_map { |batch| request(batch, input_type) }
  end

  private

  def request(batch, input_type)
    attempts = 0
    begin
      attempts += 1
      response = post(input: batch, model: @model, input_type: input_type, output_dimension: @dimensions)
      case response
      when Net::HTTPSuccess
        JSON.parse(response.body).fetch("data").sort_by { |d| d["index"] }.map { |d| d["embedding"] }
      when Net::HTTPTooManyRequests, Net::HTTPServerError
        raise Error, "Voyage API #{response.code}"
      else
        raise Error, "Voyage API #{response.code}: #{response.body.to_s.first(300)}"
      end
    rescue Error, Net::OpenTimeout, Net::ReadTimeout, SocketError => e
      retryable = !e.is_a?(Error) || e.message.match?(/API (429|5\d\d)/)
      raise unless retryable && attempts < MAX_ATTEMPTS

      sleep(2**attempts)
      retry
    end
  end

  def post(payload)
    http = Net::HTTP.new(URL.host, URL.port)
    http.use_ssl = true
    http.open_timeout = 10
    http.read_timeout = 60
    req = Net::HTTP::Post.new(URL, "Content-Type" => "application/json", "Authorization" => "Bearer #{@api_key}")
    req.body = payload.to_json
    http.request(req)
  end
end
