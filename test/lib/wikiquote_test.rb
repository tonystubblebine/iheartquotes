require "test_helper"
require "tempfile"

class WikiquoteParserTest < ActiveSupport::TestCase
  P = Wikiquote::Parser

  test "clean strips wiki markup" do
    raw = "''Hello'' [[World|wide world]] and [[plain]] [https://x.org/a a link]<ref>note</ref> {{cite|x=1}} &amp; more<br>text"
    assert_equal "Hello wide world and plain a link & more text", P.clean(raw)
  end

  test "people are recognized by their categories" do
    assert P.person_page?("blah [[Category:1632 births]]")
    assert P.person_page?("[[Category:Living people]]")
    assert_not P.person_page?("[[Category:History]]")
  end

  test "display_title drops a disambiguation suffix" do
    assert_equal "Dave Murray", P.display_title("Dave Murray (musician)")
  end

  test "quotes under Quotes headings are found, with their sources; other sections are skipped" do
    text = <<~WIKI
      Intro text that is not a quote.
      * A bullet before any heading is ignored, even though it is long enough.
      == Quotes ==
      * Sophistry is only fit to make men more conceited in their ignorance.
      ** ''Essay'' (1690), [[w:Some Place|book]] ch. 3 [https://example.org/essay.html link]
      *** Deeper detail is ignored
      * Second quote with no source line at all, but plenty of words.
      === Sourced ===
      * Third quote in a nested section, also with plenty of words in it.
      == Misattributed ==
      * A misattributed quote should never be imported by anything at all.
      == Quotes about Locke ==
      * Locke was a philosopher who wrote many things about government.
      == External links ==
      * [https://example.org A link to somewhere interesting and long enough]
    WIKI
    found = P.candidates(text)
    assert_equal [ "Sophistry is only fit to make men more conceited in their ignorance.",
                   "Second quote with no source line at all, but plenty of words.",
                   "Third quote in a nested section, also with plenty of words in it." ], found.map(&:text)
    assert_equal "Essay (1690), book ch. 3 link", found.first.source
    assert_equal "https://example.org/essay.html", found.first.source_url
    assert_equal [ "Some Place" ], found.first.source_links
    assert_nil found[1].source
    assert found.none?(&:strict)
  end

  test "bare web addresses are taken out of a citation title but kept as its url" do
    text = "== Quotes ==\n* A quote that is definitely long enough to be accepted.\n** Heavyweight champion Jack Dempsey http://coxscorner.tripod.com/greb.html\n* Another quote that is definitely long enough to count.\n** ''Some Book'' (1999), see (https://example.org/x) -\n"
    first, second = P.candidates(text)
    assert_equal "Heavyweight champion Jack Dempsey", first.source
    assert_equal "http://coxscorner.tripod.com/greb.html", first.source_url
    assert_equal "Some Book (1999), see", second.source
    assert_equal "https://example.org/x", second.source_url
  end

  test "disputed subsections inside Quotes are skipped" do
    text = "== Quotes ==\n* A real quote that is long enough to count as one.\n=== Disputed ===\n* A disputed quote that should be left out of everything.\n=== 1990s ===\n* A quote from the nineties, which is also long enough.\n"
    assert_equal [ "A real quote that is long enough to count as one.", "A quote from the nineties, which is also long enough." ],
                 P.candidates(text).map(&:text)
  end

  test "pages without a Quotes heading use their other headings, with a stricter filter" do
    text = "== Timothy Jansky ==\n* [Walks out] And it's a very good thing that I did.\n* Cast member as Someone\n== Cast ==\n* Someone as Somebody else in the film, long enough too.\n"
    found = P.candidates(text)
    assert_equal 2, found.size
    assert found.all?(&:strict)
    assert_equal [ true, false ], found.map { |c| P.acceptable?(c) }
  end

  test "pages that have a Quotes heading only use a few extra headings" do
    text = "== Quotes ==\n* A quote that is definitely long enough to be accepted.\n== Song lyrics ==\n* Some lyrics that are long enough to be accepted here.\n== Early life ==\n* Moved to a town in the north of the country in 1952.\n"
    assert_equal 2, P.candidates(text).size
  end

  test "acceptable? rejects short, link-like and non-text candidates" do
    cand = ->(t, strict = false) { P::Candidate.new(text: t, strict: strict, source_links: []) }
    assert P.acceptable?(cand.("A perfectly ordinary quotation, long enough."))
    assert_not P.acceptable?(cand.("Too short"))
    assert_not P.acceptable?(cand.("See https://example.org for a very long description of it"))
    assert_not P.acceptable?(cand.("See also the article on something else entirely"))
    assert_not P.acceptable?(cand.("1234 5678 9012 3456 7890 1234 5678"))
    assert_not P.acceptable?(cand.("A sentence fragment with no ending punctuation at all", true))
    assert P.acceptable?(cand.("A whole sentence that ends with a full stop.", true))
  end
end

class WikiquoteImporterTest < ActiveSupport::TestCase
  PAGES = {
    "John Locke" => <<~WIKI,
      '''John Locke''' was a philosopher. [[Category:1632 births]]
      == Quotes ==
      * Sophistry is only fit to make men more conceited in their ignorance.
      ** ''An Essay Concerning Human Understanding'' (1690) [https://example.org/essay.html read it]
      * Wisdom is rarely found on the best-seller list!
      * The shared quote that lives on both a person page and a topic page.
      == Misattributed ==
      * Something Locke never said, but which is long enough to be a quote.
    WIKI
    "Leo Strauss" => <<~WIKI,
      [[Category:1899 births]]
      == Quotes ==
      * Our understanding of the thought of the past is liable to be more adequate.
      ** ''What is Political Philosophy?'' (1959), p. 68
    WIKI
    "Historicism" => <<~WIKI,
      [[Category:History]]
      == Quotes ==
      * The shared quote that lives on both a person page and a topic page.
      * An idea expressed by a known author whose page exists in the dump.
      ** [[Leo Strauss]], ''What is Political Philosophy?'', p. 68
      * A plain-text source naming a person without linking to them at all.
      ** Leo Strauss, Natural Right and History (1953)
      * An idea from someone who has no page here, so the topic is the category.
      ** Some Stranger, A Book (1999)
    WIKI
    "The Running Man (2025 film)" => <<~WIKI,
      == Dan Killian ==
      * [Applauding Ben after being led off stage] My eye for talent remains unmatched.
      * Fragment
      == Cast ==
      * Somebody as Dan Killian in the film, which is a long enough line.
    WIKI
    "Disambiguation page" => "{{disambig}}\n== Quotes ==\n* This should never be imported because the page is a disambiguation.\n",
    "Old title" => "#REDIRECT [[John Locke]]\n"
  }.freeze

  def xml
    pages = PAGES.map do |title, text|
      redirect = text.start_with?("#REDIRECT") ? "<redirect title=\"John Locke\" />" : ""
      "<page><title>#{title}</title><ns>0</ns>#{redirect}<revision><text xml:space=\"preserve\">#{CGI.escapeHTML(text)}</text></revision></page>"
    end
    talk = "<page><title>Talk:John Locke</title><ns>1</ns><revision><text>* A talk page bullet that should not be imported at all.\n== Quotes ==\n* A talk page quote that should not be imported at all, ever.</text></revision></page>"
    %(<mediawiki xmlns="http://www.mediawiki.org/xml/export-0.11/"><siteinfo><sitename>Wikiquote</sitename></siteinfo>#{pages.join}#{talk}</mediawiki>)
  end

  def run_import(**options)
    Tempfile.create([ "wq", ".xml" ]) do |file|
      file.write(xml)
      file.flush
      Wikiquote::Importer.new(file.path, out: StringIO.new, **options).call
    end
  end

  def find(text)
    Quote.find_by!(text_key: Quote.text_key(text))
  end

  test "imports quotes with author categories, citations and attribution" do
    stats = run_import

    locke = find("Sophistry is only fit to make men more conceited in their ignorance.")
    assert_equal "John Locke", locke.author
    assert_equal "john_locke", locke.source
    assert_equal [ "john_locke" ], locke.tag_names
    assert_equal "An Essay Concerning Human Understanding (1690) read it", locke.citation_title
    assert_equal "https://example.org/essay.html", locke.citation_url
    assert_equal "Wikiquote: John Locke", locke.attribution_name
    assert_equal "https://en.wikiquote.org/wiki/John_Locke", locke.attribution_url
    assert locke.attributed?

    strauss = find("Our understanding of the thought of the past is liable to be more adequate.")
    assert_equal "leo_strauss", strauss.source

    assert_equal 7, stats.imported
    assert_operator Quote.where(source: "john_locke").count, :==, 2
  end

  test "a quote on topic pages gets its author from a link or from plain text, else the topic is the category" do
    run_import
    linked = find("An idea expressed by a known author whose page exists in the dump.")
    assert_equal "Leo Strauss", linked.author
    assert_equal "leo_strauss", linked.source
    assert_equal "Leo Strauss, What is Political Philosophy?, p. 68", linked.citation_title
    assert_equal "Wikiquote: Historicism", linked.attribution_name

    plain = find("A plain-text source naming a person without linking to them at all.")
    assert_equal "Leo Strauss", plain.author
    assert_equal "Leo Strauss, Natural Right and History (1953)", plain.citation_title

    stranger = find("An idea from someone who has no page here, so the topic is the category.")
    assert_nil stranger.author
    assert_equal "historicism", stranger.source
    assert_equal "Some Stranger, A Book (1999)", stranger.citation_title
  end

  test "a quote on both a person page and a topic page is imported once, from the person page" do
    run_import
    shared = Quote.where(text_key: Quote.text_key("The shared quote that lives on both a person page and a topic page."))
    assert_equal 1, shared.count
    assert_equal "John Locke", shared.first.author
    assert_equal "Wikiquote: John Locke", shared.first.attribution_name
  end

  test "quotes already on the site are skipped, including ones stored with an attribution line" do
    Quote.create!(body: "Sophistry is only fit to make men more conceited in their ignorance.\n-- John Locke", source: "old", slug: "old_locke")
    stats = run_import
    assert_equal 2, stats.already_here
    assert_equal 1, Quote.where("body LIKE 'Sophistry%'").count
    assert_equal 1, Quote.where("body LIKE 'Wisdom is rarely found%'").count, "a fixture quote (no text_key yet) is not duplicated"
  end

  test "pages without a Quotes heading import their sentence-like bullets under the page's category" do
    run_import
    line = find("[Applauding Ben after being led off stage] My eye for talent remains unmatched.")
    assert_equal "the_running_man", line.source
    assert_nil line.author
    assert_not Quote.exists?(text_key: Quote.text_key("Fragment"))
    assert_not Quote.exists?(text_key: Quote.text_key("Somebody as Dan Killian in the film, which is a long enough line."))
  end

  test "redirects, disambiguation pages, other namespaces and misattributed sections are ignored" do
    run_import
    assert_not Quote.exists?(text_key: Quote.text_key("This should never be imported because the page is a disambiguation."))
    assert_not Quote.exists?(text_key: Quote.text_key("A talk page quote that should not be imported at all, ever."))
    assert_not Quote.exists?(text_key: Quote.text_key("Something Locke never said, but which is long enough to be a quote."))
  end

  test "dry run counts without writing, and a re-run imports nothing new" do
    before = Quote.count
    dry = run_import(dry_run: true)
    assert_operator dry.imported, :>, 0
    assert_equal before, Quote.count

    first = run_import
    assert_equal dry.imported, first.imported
    again = run_import
    assert_equal 0, again.imported
  end

  test "limit stops early" do
    stats = run_import(limit: 3)
    assert_equal 3, stats.imported
  end

  test "slugs stay unique and records pass model validation" do
    run_import
    assert_equal Quote.count, Quote.distinct.count(:slug)
    Quote.where.not(attribution_name: nil).find_each { |q| assert q.valid?, q.errors.full_messages.to_sentence }
  end
end
