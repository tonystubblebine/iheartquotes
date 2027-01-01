require "test_helper"

class QuoteTest < ActiveSupport::TestCase
  test "computes counts and a slug on create" do
    quote = Quote.create!(body: "Hello,   World!\r\nSecond line.\r\n", source: "misc")
    assert_equal "hello_world", quote.slug
    assert_equal "Hello,   World!\nSecond line.\n", quote.body
    assert_equal 2, quote.line_count
    assert_equal quote.body.length, quote.character_count
  end

  test "slugs are made unique" do
    a = Quote.create!(body: "Same words\nfirst version")
    b = Quote.create!(body: "Same words\nsecond version")
    assert_equal "same_words", a.slug
    assert_equal "same_words_2", b.slug
  end

  test "requires a body" do
    assert_not Quote.new(body: "").valid?
  end

  test "find_by_slug_or_id! accepts slugs and legacy ids" do
    assert_equal quotes(:dune), Quote.find_by_slug_or_id!("fear_is_the_mind_killer")
    assert_equal quotes(:dune), Quote.find_by_slug_or_id!(quotes(:dune).id.to_s)
    assert_raises(ActiveRecord::RecordNotFound) { Quote.find_by_slug_or_id!("nope") }
  end

  test "random honors source and size filters" do
    20.times do
      assert_equal "dune", Quote.random(source: "dune").source
      assert_includes %w[dune literature], Quote.random(source: "dune+literature").source
      assert_equal quotes(:long), Quote.random(min_lines: 3)
      assert_equal quotes(:long), Quote.random(min_characters: 100)
      assert_not_equal quotes(:long), Quote.random(max_lines: 3)
      assert_not_equal quotes(:long), Quote.random(max_characters: 100)
    end
  end

  test "random returns nil when nothing matches" do
    assert_nil Quote.random(source: "nonexistent")
  end

  test "next_in and previous_in stay within the source" do
    first, second = [ quotes(:wisdom), quotes(:long) ].sort_by(&:id)
    assert_equal second, first.next_in("fortune")
    assert_equal first, second.previous_in("fortune")
    assert_nil second.next_in("fortune")
    assert_nil quotes(:dune).next_in("dune")
  end

  test "genres groups sources by genre" do
    genres = Quote.genres
    assert_equal [ [ "dune", 1 ] ], genres["scifi"]
    assert_equal [ [ "fortune", 2 ], [ "literature", 1 ] ], genres["general"]
  end

  test "tag_list= replaces tags" do
    quote = quotes(:dune)
    quote.tag_list = 'dune "frank herbert"'
    quote.save!
    assert_equal [ "dune", "frank herbert" ], quote.reload.tag_names.sort
  end

  test "as_api_json" do
    json = quotes(:wisdom).as_api_json("http://x/y")
    assert_equal "Wisdom is rarely found on the best-seller list.", json[:quote]
    assert_equal %w[fortune misc_stuff], json[:tags].sort
  end

  test "citation urls must be http or https addresses" do
    quote = quotes(:wisdom)
    quote.citation_url = "https://medium.com/p/abc"
    assert quote.valid?
    [ "javascript:alert(1)", "ftp://example.com/x", "not a url", "https://" ].each do |bad|
      quote.citation_url = bad
      assert_not quote.valid?, "#{bad.inspect} should be rejected"
    end
    quote.citation_url = ""
    assert quote.valid?
  end

  test "cited? and the API json include the citation" do
    quote = quotes(:wisdom)
    assert_not quote.cited?
    quote.update!(citation_title: "A post", citation_url: "https://medium.com/p/abc")
    assert quote.cited?
    json = quote.as_api_json("http://x/y")
    assert_equal "A post", json[:citation_title]
    assert_equal "https://medium.com/p/abc", json[:citation_url]
  end

  test "slugs are cut at a word boundary to about 100 characters" do
    long = "word " * 60
    slug = Quote.make_slug(long)
    assert_operator slug.length, :<=, 100
    assert_match(/\Aword(_word)+\z/, slug)
    assert_equal "hello_world", Quote.make_slug("Hello,   World!")
    assert_equal "a" * 100, Quote.make_slug("a" * 300), "a single long word is cut at 100"
  end
end
