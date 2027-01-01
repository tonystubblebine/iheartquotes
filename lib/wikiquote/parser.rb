require "cgi"

module Wikiquote
  # Pulls quotes out of a Wikiquote article's wikitext.
  #
  # Articles are about a person, a work or a topic. Quotes are top-level bullets
  # (`* ...`), usually under a "Quotes" heading, and a sub-bullet (`** ...`) gives
  # the quote's source. Pages without a "Quotes" heading (films with a section per
  # character, proverb lists by letter) keep quotes under other headings.
  module Parser
    Candidate = Struct.new(:text, :source, :source_url, :source_links, :strict, keyword_init: true)

    QUOTE_SECTIONS = %w[quotes sourced attributed unsourced quotations].freeze
    # Only used on pages that do have a "Quotes" section.
    EXTRA_SECTIONS = [ "song lyrics", "lyrics", "poems", "poetry", "speeches", "sayings", "proverbs", "aphorisms",
                      "letters", "interviews", "essays", "maxims", "epigrams" ].freeze
    SKIP_SECTIONS = [ "about", "misattributed", "disputed", "see also", "external links", "external link", "references",
                     "further reading", "notes", "cast", "voice cast", "dialogue", "taglines", "sources", "bibliography",
                     "works", "filmography", "discography", "episodes", "characters", "gallery", "awards", "footnotes",
                     "citations", "links", "resources", "trivia", "plot", "synopsis", "summary" ].freeze
    SKIP_HEADING = /\A(quotes about|about |misattributed|disputed|attributed to others|quotes? regarding|regarding)/
    PERSON_CATEGORY = /\[\[Category:(?:\d{1,4}(?: BC)? (?:births|deaths)|Living people|(?:Women|Men) born)/i

    module_function

    def clean(string)
      s = string.dup
      s.gsub!(%r{<ref[^>]*?/>}, "")
      s.gsub!(%r{<ref[^>]*>.*?</ref>}m, "")
      s.gsub!(/<!--.*?-->/m, "")
      4.times { s.gsub!(/\{\{[^{}]*\}\}/, "") }
      s.gsub!(/\[\[(?:File|Image|Category):[^\]]*\]\]/i, "")
      s.gsub!(/\[\[[^\]|]*\|([^\]]*)\]\]/, '\1')
      s.gsub!(/\[\[([^\]]*)\]\]/, '\1')
      s.gsub!(%r{\[https?://[^\s\]]+\s+([^\]]*)\]}, '\1')
      s.gsub!(%r{\[https?://[^\s\]]+\]}, "")
      s.gsub!(/'{2,5}/, "")
      s.gsub!(%r{<br\s*/?>}i, " ")
      s.gsub!(%r{</?[a-zA-Z][^>]*>}, "")
      CGI.unescapeHTML(s).tr(" ", " ").gsub(/\s+/, " ").strip
    end

    # A source line as a citation title: cleaned, with bare web addresses taken out
    # (the address itself goes in the citation URL).
    def clean_source(raw)
      clean(raw).gsub(%r{\(?https?://\S+\)?}, "").gsub(/\s+/, " ").sub(/[\s\-\u2013\u2014:,;(\[]+\z/, "").strip.presence
    end

    def person_page?(text)
      text.match?(PERSON_CATEGORY)
    end

    # "Dave Murray (musician)" -> "Dave Murray"
    def display_title(title)
      title.sub(/\s*\([^)]*\)\z/, "").strip
    end

    def redirect?(text)
      text.lstrip.downcase.start_with?("#redirect")
    end

    def disambiguation?(text)
      text.match?(/\{\{\s*disambig/i)
    end

    # All candidate quotes on a page, in order.
    def candidates(text)
      has_quotes = has_quotes_section?(text)
      mode = nil
      skipping = false
      current = nil
      found = []

      text.each_line do |raw|
        line = raw.chomp
        if (m = line.match(/\A(={2,4})\s*(.+?)\s*\1\s*\z/))
          name = clean(m[2]).downcase
          if m[1].length == 2
            mode = section_mode(name, has_quotes)
            skipping = false
          else
            skipping = name.match?(SKIP_HEADING)
          end
          current = nil
        elsif mode.nil? || skipping
          next
        elsif line.match?(/\A\*(?![*:#])/)
          current = Candidate.new(text: clean(line[1..]), source: nil, source_links: [], strict: mode == :generic)
          found << current
        elsif line.match?(/\A\*\*(?![*:#])/) && current && current.source.nil?
          raw_source = line[2..]
          current.source = clean_source(raw_source)
          current.source_url = url_in(raw_source)
          current.source_links = raw_source.scan(/\[\[(?:w:)?([^\]|#]+)/).flatten.map(&:strip)
        elsif line.match?(/\A[*#:]/)
          next
        else
          current = nil
        end
      end
      found
    end

    def acceptable?(candidate)
      t = candidate.text
      return false unless t.length.between?(15, 2000)
      return false if t.match?(%r{https?://|\[\[|\]\]|\{\{|\}\}|<|__[A-Z]+__})
      return false if t.match?(/\A(see|also see|for |main article|quotes about)\b/i)
      return false if t.count("a-zA-ZÀ-ɏͰ-ϿЀ-ӿ") < 0.6 * t.length

      words = t.split.size
      return false if words < 3
      return true unless candidate.strict

      words >= 5 && t.match?(/[.!?…"”’')]\z/) && !t.match?(/\(\d{4}\)\s*\z/)
    end

    def has_quotes_section?(text)
      text.scan(/^==\s*([^=\n]+?)\s*==\s*$/).any? { |(name)| QUOTE_SECTIONS.include?(clean(name).downcase) }
    end

    def section_mode(name, has_quotes)
      return nil if SKIP_SECTIONS.include?(name) || name.match?(SKIP_HEADING)
      return :quotes if QUOTE_SECTIONS.include?(name)
      return (EXTRA_SECTIONS.include?(name) ? :quotes : nil) if has_quotes

      :generic
    end

    def url_in(raw)
      url = raw[%r{https?://[^\s\]|<>{}]+}]
      url&.sub(/[.,;:)]+\z/, "")
    end
  end
end
