require "test_helper"

class QuoteSheetImporterTest < ActiveSupport::TestCase
  CSV_TEXT = <<~CSV
    Passage,Story,URL
    "Attention is not merit.","The State of Medium",https://medium.com/p/f633e21a172a
    "Great writing comes from writers who are busy living, not busy hustling.","State of Medium, Part 2",https://medium.com/p/c54d1706a9b4
    "A quote with no citation",,
    ,"A row with no passage",https://example.com
    "Bad link","Some story",javascript:alert(1)
  CSV

  def import(text = CSV_TEXT, source: "medium")
    QuoteSheetImporter.new(text, source: source).import!
  end

  test "adds quotes with their citations and a source tag" do
    result = import
    assert_equal 3, result.created
    assert_equal 2, result.skipped
    assert_equal 1, result.problems.size
    assert_match(/row 6: Citation url must be an http or https address/, result.problems.first)

    quote = Quote.find_by!(text_key: Quote.text_key("Attention is not merit."))
    assert_equal "The State of Medium", quote.citation_title
    assert_equal "https://medium.com/p/f633e21a172a", quote.citation_url
    assert_equal "medium", quote.source
    assert_equal [ "medium" ], quote.tag_names
    assert_not Quote.exists?(text_key: Quote.text_key("Bad link"))

    commas = Quote.find_by!(text_key: Quote.text_key("Great writing comes from writers who are busy living, not busy hustling."))
    assert_equal "State of Medium, Part 2", commas.citation_title
  end

  test "re-running changes nothing, and picks up new rows and changed citations" do
    import
    again = import
    assert_equal 0, again.created
    assert_equal 3, again.unchanged

    changed = CSV_TEXT.sub("The State of Medium", "State of Medium (revised)") + %(\n"A brand new quote","New story",https://medium.com/p/abc123\n)
    third = import(changed)
    assert_equal 1, third.created
    assert_equal 1, third.updated
    assert_equal "State of Medium (revised)", Quote.find_by!(text_key: Quote.text_key("Attention is not merit.")).citation_title
  end

  test "adds a citation to a quote that already exists without one" do
    existing = Quote.create!(body: "Attention is not merit.", source: "fortune")
    result = import
    assert_equal 1, result.updated
    assert_equal "The State of Medium", existing.reload.citation_title
    assert_equal "fortune", existing.source
  end

  test "understands header variations and a byte order mark" do
    result = import("﻿Quote,Citation Title,Citation URL\n\"Hello there\",\"A post\",https://example.com/post\n")
    assert_equal 1, result.created
    assert_equal "A post", Quote.find_by!(text_key: Quote.text_key("Hello there")).citation_title
  end

  test "a passage column is required" do
    assert_raises(QuoteSheetImporter::Error) { import("Foo,Bar\n1,2\n") }
  end

  test "sheet_id accepts a url or an id" do
    assert_equal "abc_123-X", QuoteSheetImporter.sheet_id("https://docs.google.com/spreadsheets/d/abc_123-X/edit?usp=sharing")
    assert_equal "abc_123-X", QuoteSheetImporter.sheet_id(" abc_123-X ")
  end
end
