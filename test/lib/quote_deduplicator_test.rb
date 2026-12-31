require "test_helper"

class QuoteDeduplicatorTest < ActiveSupport::TestCase
  setup do
    @out = StringIO.new
    # Three copies of one quote: differing in punctuation, spacing and case.
    @popular = create_copy!(body: "Nuclear war can ruin your whole compile.", source: "fortune", slug: "nuke_a")
    @old = create_copy!(body: "nuclear war can  ruin your whole compile", source: "esr", slug: "nuke_b")
    @new = create_copy!(body: "\"NUCLEAR war can ruin your whole compile!!\"", source: "codehappy", slug: "nuke_c")
    @popular.update_columns(score: 2)
    @popular.hearts.create!(session_id: "a")
    @popular.hearts.create!(session_id: "b")
    @old.hearts.create!(session_id: "c")
    @new.hearts.create!(session_id: "d")
    @popular.update_columns(score: 2)
    @old.tag_list = "esr shared"
    @new.tag_list = "shared"
    @popular.tag_list = "fortune"
  end

  def run_dedupe(apply:)
    QuoteDeduplicator.new(apply: apply, out: @out).call
  end

  test "dry run reports but changes nothing" do
    before = Quote.count
    result = run_dedupe(apply: false)
    assert_equal 1, result.groups
    assert_equal 2, result.removed
    assert_equal before, Quote.count
    assert_includes @out.string, "would be removed"
  end

  test "keeps the best-loved copy and moves hearts and tags onto it" do
    run_dedupe(apply: true)

    assert Quote.exists?(@popular.id)
    assert_not Quote.exists?(@old.id)
    assert_not Quote.exists?(@new.id)

    @popular.reload
    assert_equal 4, @popular.hearts.count
    assert_equal 4, @popular.score
    assert_equal %w[esr fortune shared], @popular.tags.pluck(:name).sort
    assert_equal 0, Tagging.where(quote_id: [ @old.id, @new.id ]).count
  end

  test "stores a text_key on every surviving quote" do
    run_dedupe(apply: true)
    assert_equal 0, Quote.where(text_key: nil).count
    assert_equal Quote.text_key(@popular.body), @popular.reload.text_key
  end

  test "unrelated quotes are untouched and a second run finds nothing" do
    run_dedupe(apply: true)
    assert Quote.exists?(quotes(:dune).id)
    again = run_dedupe(apply: true)
    assert_equal 0, again.removed
  end

  test "new quotes that duplicate an existing one are rejected" do
    run_dedupe(apply: true)
    copy = Quote.new(body: "NUCLEAR WAR can ruin your whole compile!!", source: "x")
    assert_not copy.valid?
    assert_includes copy.errors[:text_key].join, "already exist"
  end
end
