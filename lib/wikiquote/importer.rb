require "digest"

module Wikiquote
  # Bulk-imports quotes from a Wikiquote dump. Categories (tags) come from the
  # quote's author where that can be worked out, else from the page title. Quotes
  # that are already on the site, or appear twice in the dump, are skipped.
  # Safe to re-run: what was imported before counts as "already on the site".
  class Importer
    BATCH = 2000
    LICENSE_NOTE = "Wikiquote"

    Stats = Struct.new(:pages, :candidates, :rejected, :already_here, :duplicates, :imported, :tags_created,
                       :by_person_page, :with_citation, keyword_init: true)

    def initialize(source, dry_run: false, limit: nil, out: $stdout)
      @source = source
      @dry_run = dry_run
      @limit = limit
      @out = out
      @stats = Stats.new(pages: 0, candidates: 0, rejected: 0, already_here: 0, duplicates: 0, imported: 0,
                         tags_created: 0, by_person_page: 0, with_citation: 0)
    end

    attr_reader :stats

    def call
      load_existing
      first_pass
      second_pass
      @stats
    end

    private

    # --- what we already have -------------------------------------------------

    def load_existing
      @existing = Set.new
      Quote.where.not(text_key: nil).pluck(:text_key).each { |k| @existing << k[0, 16].to_i(16) }
      # Quotes without a text_key yet, by their text.
      Quote.where(text_key: nil).pluck(:body).each { |body| @existing << key(body) }
      # Older quotes keep their "-- Author" line in the body, so also match without it.
      Quote.where("body ~ '\\n\\s*(-{1,3}|—)\\s*\\S'").pluck(:body).each do |body|
        @existing << key(Quote.split_attribution(body).first)
      end
      @slugs = Set.new(Quote.pluck(:slug).map(&:hash))
      @tag_ids = Tag.pluck(:name, :id).to_h
      @out.puts "Already on the site: #{Quote.count} quotes, #{@existing.size} distinct texts."
    end

    # --- pass 1: who are the people, and which quotes live on their pages ------

    def first_pass
      @person_titles = Set.new
      @person_keys = Set.new
      @out.puts "Pass 1: finding people and their quotes..."
      each_article do |page|
        next unless Parser.person_page?(page.text)

        @person_titles << page.title
        @person_titles << Parser.display_title(page.title)
        Parser.candidates(page.text).each { |c| @person_keys << key(c.text) if Parser.acceptable?(c) }
      end
      @out.puts "  #{@person_titles.size} person titles, #{@person_keys.size} quotes on person pages."
    end

    # --- pass 2: import ----------------------------------------------------------

    def second_pass
      @seen = Set.new
      @rows = []
      @out.puts "Pass 2: #{@dry_run ? 'counting' : 'importing'}..."
      catch(:limit) do
        each_article { |page| import_page(page) }
      end
      flush
      @out.puts "  done."
    end

    def import_page(page)
      @stats.pages += 1
      person = Parser.person_page?(page.text)
      name = Parser.display_title(page.title)

      Parser.candidates(page.text).each do |candidate|
        @stats.candidates += 1
        next(@stats.rejected += 1) unless Parser.acceptable?(candidate)

        k = key(candidate.text)
        next(@stats.already_here += 1) if @existing.include?(k)
        # A quote on a person's page is imported from there, with the person as author.
        next(@stats.duplicates += 1) if !person && @person_keys.include?(k)
        next(@stats.duplicates += 1) unless @seen.add?(k)

        author = person ? name : find_author(candidate)
        add_row(page, candidate, author || name, author)
        @stats.by_person_page += 1 if person
        throw :limit if @limit && @stats.imported + @rows.size >= @limit
      end
    end

    def find_author(candidate)
      candidate.source_links.each do |link|
        return Parser.display_title(link) if @person_titles.include?(link) || @person_titles.include?(Parser.display_title(link))
      end
      lead = candidate.source.to_s[/\A(\p{Lu}[^,()\[\]:;–—]{2,45}?)\s*[,(:–—]/, 1]&.strip
      lead if lead && @person_titles.include?(lead)
    end

    def add_row(page, candidate, category, author)
      body = candidate.text
      @stats.with_citation += 1 if candidate.source
      @rows << {
        slug: unique_slug(body),
        body: body,
        source: slugify(category),
        author: author&.first(255),
        citation_title: candidate.source&.first(500),
        citation_url: candidate.source_url&.then { |u| u if u.length <= 2000 },
        attribution_name: "#{LICENSE_NOTE}: #{Parser.display_title(page.title)}".first(500),
        attribution_url: "https://en.wikiquote.org/wiki/#{ERB::Util.url_encode(page.title.tr(' ', '_'))}",
        line_count: body.count("\n"),
        character_count: body.length,
        text_key: Quote.text_key(body)
      }
      flush if @rows.size >= BATCH
    end

    def flush
      return if @rows.empty?

      rows, @rows = @rows, []
      if @dry_run
        @stats.imported += rows.size
        return
      end

      Quote.transaction do
        tag_ids = ensure_tags(rows.map { |r| r[:source] }.uniq)
        result = Quote.insert_all(rows, returning: %w[id slug])
        source_by_slug = rows.to_h { |r| [ r[:slug], r[:source] ] }
        taggings = result.rows.map { |id, slug| { quote_id: id, tag_id: tag_ids.fetch(source_by_slug.fetch(slug)) } }
        Tagging.insert_all(taggings)
      end
      @stats.imported += rows.size
      @out.puts "  #{@stats.imported} imported..." if (@stats.imported % 20_000) < BATCH
    end

    def ensure_tags(names)
      missing = names.reject { |n| @tag_ids.key?(n) }
      if missing.any?
        Tag.insert_all(missing.map { |n| { name: n } }, returning: %w[id name]).rows.each { |id, n| @tag_ids[n] = id }
        @stats.tags_created += missing.size
      end
      @tag_ids
    end

    # --- helpers -----------------------------------------------------------------

    def each_article
      Dump.each_page(@source) do |page|
        next unless page.ns == "0" && !page.redirect
        next if Parser.redirect?(page.text) || Parser.disambiguation?(page.text)

        yield page
      end
    end

    def key(text)
      Quote.text_key(text)[0, 16].to_i(16)
    end

    def unique_slug(body)
      base = Quote.make_slug(body).presence || "quote"
      slug = base
      index = 1
      slug = "#{base}_#{index += 1}" until @slugs.add?(slug.hash)
      slug
    end

    def slugify(name)
      I18n.transliterate(name.to_s).downcase.gsub(/[^a-z0-9]+/, "_").squeeze("_").delete_prefix("_").delete_suffix("_").first(100).presence || "wikiquote"
    end
  end
end
