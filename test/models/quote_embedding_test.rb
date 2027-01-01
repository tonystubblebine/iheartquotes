require "test_helper"

class QuoteEmbeddingTest < ActiveSupport::TestCase
  # A 256-dimension vector pointing mostly along axis `axis`, nudged by `tilt` toward axis 0.
  def vec(axis, tilt = 0.0)
    Array.new(256, 0.0).tap { |v| v[axis] = 1.0; v[0] += tilt }
  end

  class FakeClient
    attr_reader :calls
    def initialize = @calls = []
    def model = "fake-model"

    def embed(texts, input_type:)
      @calls << texts
      texts.map { |t| Array.new(256, 0.0).tap { |v| v[t.length % 256] = 1.0 } }
    end
  end

  test "embed_missing! embeds only quotes without embeddings and can be re-run" do
    quotes(:wisdom).update_columns(embedding: vec(1), embedding_model: "old")
    client = FakeClient.new

    assert_equal 3, Quote.embed_missing!(client: client, batch_size: 2)
    assert_equal 2, client.calls.size, "batches of 2"
    assert_equal "old", quotes(:wisdom).reload.embedding_model, "existing embeddings are left alone"
    assert_equal "fake-model", quotes(:dune).reload.embedding_model
    assert_equal 256, quotes(:dune).embedding.size

    assert_equal 0, Quote.embed_missing!(client: client)
  end

  test "embedding_text collapses whitespace" do
    assert_equal "I must not fear. Fear is the mind-killer.", quotes(:dune).embedding_text
  end

  test "similar returns nearest quotes by cosine distance, excluding itself" do
    quotes(:wisdom).update_columns(embedding: vec(1))
    quotes(:dune).update_columns(embedding: vec(1, 0.2))
    quotes(:long).update_columns(embedding: vec(2))
    quotes(:quoted).update_columns(embedding: vec(1, 0.9))

    assert_equal [ quotes(:dune), quotes(:quoted), quotes(:long) ], quotes(:wisdom).similar(3).to_a
    assert_equal [ quotes(:dune) ], quotes(:wisdom).similar(1).to_a
  end

  test "similar leaves out copies of the quote itself and collapses copies of results" do
    quotes(:wisdom).update_columns(embedding: vec(1))
    # Same words as :wisdom, different punctuation and spacing.
    copy = create_copy!(body: "Wisdom is  rarely found on the BEST SELLER list", source: "other")
    copy.update_columns(embedding: vec(1))
    quotes(:dune).update_columns(embedding: vec(1, 0.2), score: 0)
    # Three copies of :dune's text; the best-loved one should win.
    loved = create_copy!(body: "I must not fear. Fear is the mind killer!", source: "a", score: 7)
    old = create_copy!(body: "i must not fear.   fear is the mind-killer", source: "b")
    loved.update_columns(embedding: vec(1, 0.2))
    old.update_columns(embedding: vec(1, 0.2))
    quotes(:long).update_columns(embedding: vec(2))

    result = quotes(:wisdom).similar(5)
    assert_equal [ loved, quotes(:long) ], result
  end

  test "similar is empty without an embedding" do
    assert_empty quotes(:wisdom).similar
  end
end
