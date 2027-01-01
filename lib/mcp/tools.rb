module Mcp
  # The tools the server offers. Every result that carries a quote carries its source as given, its
  # link, and the Wikiquote credit and license where the text comes from Wikiquote. Nothing here
  # says a quote is verified: the collection does not check quotes for accuracy.
  class Tools
    class ToolError < StandardError; end

    MAX_LIMIT = 20
    DEFAULT_LIMIT = 10
    MAX_MEANING_TEXT = 300

    PROMPTS = [
      "Do you agree? Write about a time this was true for you, or a time it was not.",
      "Who needs to hear this right now? Write to them.",
      "What does this quote leave out? Write the other half.",
      "Write the story behind this line: what happened to make someone say it?",
      "Take the opposing view and argue it as well as you can.",
      "Use this as your last line. Write the piece that earns it.",
      "What would this look like in your job, your home, your week? Make it specific."
    ].freeze

    def initialize(base_url:, ip: nil, embedder: nil)
      @base_url = base_url.to_s.chomp("/")
      @ip = ip
      @embedder = embedder || ->(text) { VoyageClient.new.embed([ text ], input_type: "query").first }
    end

    def list
      definitions.map { |name, tool| tool.slice(:title, :description, :inputSchema, :annotations).merge(name: name) }
    end

    def known?(name)
      definitions.key?(name)
    end

    def call(name, arguments)
      found = send(definitions.fetch(name)[:handler], arguments)
      response(found[:quotes], found.except(:quotes))
    rescue ToolError => e
      { content: [ { type: "text", text: e.message } ], isError: true }
    end

    private

    def definitions
      @definitions ||= {
        "search_quotes" => tool(:search_quotes, "Search quotes for a phrase",
          "Quotes containing these words in this order (exact words, no stemming), best loved first. Use this to find a quotation you already know part of.",
          { phrase: text_prop("The words to find, in order."), limit: limit_prop }, [ :phrase ]),
        "find_quotes_by_meaning" => tool(:find_quotes_by_meaning, "Find quotes by meaning",
          "Quotes closest in meaning to a short description, such as 'starting over after failure'. Pass a short topic or idea, not private or personal text: the text is sent to an embedding service. Limited to #{EmbeddingUsage.limit} such searches a day across all users; when the limit is reached it falls back to matching words.",
          { text: text_prop("A short description of the idea, at most #{MAX_MEANING_TEXT} characters."), limit: limit_prop }, [ :text ]),
        "get_quote" => tool(:get_quote, "Get one quote",
          "One quote by its id (the last part of its iheartquotes.com address), with its source and credit.",
          { id: text_prop("The quote's id, e.g. 'fear_is_the_mind_killer'.") }, [ :id ]),
        "random_quote" => tool(:random_quote, "A random quote",
          "A random quote, optionally from one category or author (authors are categories; use find_categories to find the name).",
          { category: text_prop("A category or author name, e.g. 'marcus_aurelius'. Optional.") }, []),
        "quotes_by_category" => tool(:quotes_by_category, "Quotes in a category or by an author",
          "The best-loved quotes in a category or by an author (authors are categories), a page at a time.",
          { category: text_prop("A category or author name, e.g. 'marcus_aurelius'."), limit: limit_prop,
            offset: { type: "integer", minimum: 0, description: "How many quotes to skip, for the next page." } }, [ :category ]),
        "find_categories" => tool(:find_categories, "Find categories and authors",
          "Categories and authors whose name matches some text, with how many quotes each has. Use it to find the exact name for random_quote and quotes_by_category.",
          { query: text_prop("Part of a name, e.g. 'aurelius'.") }, [ :query ]),
        "related_quotes" => tool(:related_quotes, "Quotes like this one",
          "Quotes closest in meaning to a quote already in the collection.",
          { id: text_prop("The quote's id."), limit: limit_prop }, [ :id ]),
        "writing_prompt" => tool(:writing_prompt, "A quote as a writing prompt",
          "A quote with a few prompts for writing about it. Without an id it picks a random quote.",
          { id: text_prop("The quote's id. Optional.") }, [])
      }
    end

    def tool(handler, title, description, properties, required)
      { handler: handler, title: title, description: description,
        inputSchema: { type: "object", properties: properties, required: required.map(&:to_s) },
        annotations: { readOnlyHint: true, openWorldHint: false } }
    end

    def text_prop(description)
      { type: "string", description: description }
    end

    def limit_prop
      { type: "integer", minimum: 1, maximum: MAX_LIMIT, description: "How many quotes (default #{DEFAULT_LIMIT}, at most #{MAX_LIMIT})." }
    end

    # --- The tools ---

    def search_quotes(args)
      phrase = required_text(args, "phrase")
      found = Quote.transaction do
        Quote.connection.execute("SET LOCAL statement_timeout = '4s'")
        Quote.search(phrase, limit: limit_from(args)).to_a
      end
      { quotes: found, note: ("No quote in the collection contains these words in this order." if found.empty?) }
    rescue ActiveRecord::QueryCanceled
      raise ToolError, "That phrase is too common to search for. Try a longer or rarer phrase."
    end

    def find_quotes_by_meaning(args)
      text = required_text(args, "text").first(MAX_MEANING_TEXT)
      limit = limit_from(args)
      return by_words(text, limit, "Search by meaning is not available right now; these quotes match some of your words.") unless Rails.configuration.x.similar_quotes

      key = [ "mcp/meaning", Digest::SHA256.hexdigest(text.downcase) ]
      ids = Rails.cache.read(key)
      if ids.nil?
        return by_words(text, limit, "You have reached today's limit for search by meaning from this address; these quotes match some of your words.") unless ip_allowed?
        return by_words(text, limit, "Today's limit for search by meaning has been reached; these quotes match some of your words. Try again tomorrow (UTC).") unless EmbeddingUsage.spend!

        begin
          vector = @embedder.call(text)
        rescue VoyageClient::Error, SocketError, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout
          EmbeddingUsage.refund!
          return by_words(text, limit, "Search by meaning failed; these quotes match some of your words.")
        end
        ids = Quote.closest_to(vector, limit: MAX_LIMIT).map(&:id)
        Rails.cache.write(key, ids, expires_in: 1.day)
      end
      by_id = Quote.where(id: ids).index_by(&:id)
      { quotes: ids.filter_map { |id| by_id[id] }.first(limit) }
    end

    def get_quote(args)
      { quotes: [ find_quote(args) ] }
    end

    def random_quote(args)
      category = args["category"].to_s.squish.presence
      tag = category && (Tag.exact(category) or raise ToolError, unknown_category(category))
      quote = Quote.random(source: tag&.name)
      raise ToolError, "No quote found." unless quote

      { quotes: [ quote ] }
    end

    def quotes_by_category(args)
      category = required_text(args, "category")
      tag = Tag.exact(category) or raise ToolError, unknown_category(category)
      offset = [ args["offset"].to_i, 0 ].max
      { quotes: tag.quotes.top.offset(offset).limit(limit_from(args)).to_a,
        category: tag.name, total: tag.taggings.count, offset: offset }
    end

    def find_categories(args)
      query = required_text(args, "query")
      slug = Tag.slugify(query)
      raise ToolError, "Give at least one letter or digit to look for." if slug.blank?

      tags = Tag.where("name LIKE ?", "%#{Tag.sanitize_sql_like(slug)}%")
        .order(Arel.sql(Tag.sanitize_sql_array([ "(name = ?) DESC, (name LIKE ?) DESC, length(name), name", slug, "#{Tag.sanitize_sql_like(slug)}%" ])))
        .limit(10).to_a
      counts = Tagging.where(tag_id: tags.map(&:id)).group(:tag_id).count
      categories = tags.map { |t| { name: t.name, quotes: counts[t.id].to_i, url: "#{@base_url}/tags/#{t.name}" } }
      { quotes: [], categories: categories,
        note: ("No category or author matches." if categories.empty?) }
    end

    def related_quotes(args)
      quote = find_quote(args)
      found = quote.similar(limit_from(args))
      { quotes: found, note: ("No related quotes are available for this one." if found.empty?) }
    end

    def writing_prompt(args)
      quote = args["id"].present? ? find_quote(args) : Quote.random
      raise ToolError, "No quote found." unless quote

      first = quote.id % PROMPTS.size
      prompts = PROMPTS.rotate(first).first(3)
      { quotes: [ quote ], prompts: prompts }
    end

    # --- Helpers ---

    def required_text(args, key)
      value = args[key].to_s.squish
      raise ToolError, "Missing #{key}." if value.empty?

      value
    end

    def limit_from(args)
      value = args["limit"].to_i
      value.between?(1, MAX_LIMIT) ? value : (value > MAX_LIMIT ? MAX_LIMIT : DEFAULT_LIMIT)
    end

    def find_quote(args)
      id = required_text(args, "id")
      Quote.find_by(slug: id) || raise(ToolError, "No quote with id #{id}.")
    end

    def unknown_category(name)
      "No category or author named '#{name}'. Use find_categories to look for the name."
    end

    def by_words(text, limit, note)
      { quotes: Quote.search_words(text, limit: limit).to_a, note: note }
    rescue ActiveRecord::QueryCanceled
      { quotes: [], note: note }
    end

    def ip_allowed?
      return true if @ip.blank?

      key = [ "mcp/meaning-ip", @ip, Time.now.utc.to_date.to_s ]
      count = Rails.cache.increment(key, 1, expires_in: 1.day)
      if count.nil?
        Rails.cache.write(key, 1, expires_in: 1.day)
        count = 1
      end
      count <= Rails.configuration.x.embedding_limit_per_ip
    end

    # --- Results ---

    def response(quotes, extra)
      payload = quotes.map { |quote| quote_payload(quote) }
      structured = { quotes: payload }.merge(extra.compact)
      lines = payload.map { |item| quote_text(item) }
      lines << extra[:note] if extra[:note]
      lines << extra[:prompts].map { |p| "Prompt: #{p}" }.join("\n") if extra[:prompts]
      if extra[:categories]
        lines += extra[:categories].map { |c| "#{c[:name]} (#{c[:quotes]} quotes) #{c[:url]}" }
      end
      lines << "Showing quotes #{extra[:offset] + 1} onward of #{extra[:total]} in #{extra[:category]}." if extra[:total] && payload.any?
      { content: [ { type: "text", text: lines.join("\n\n").presence || "No results." } ], structuredContent: structured }
    end

    def quote_payload(quote)
      item = { id: quote.slug, quote: quote.body.strip, category: quote.source, url: "#{@base_url}/quotes/#{quote.slug}" }
      item[:author] = quote.author if quote.author.present?
      item[:source] = { title: quote.citation_title, url: quote.citation_url }.compact if quote.cited?
      if quote.attributed?
        item[:credit] = { name: quote.attribution_name, url: quote.attribution_url,
                          license: "CC BY-SA 4.0", license_url: SeoHelper::CC_LICENSE_URL }.compact
      end
      item
    end

    def quote_text(item)
      lines = [ item[:quote] ]
      lines << "Author: #{item[:author]}" if item[:author]
      if item[:source]
        lines << "Source as given: #{[ item[:source][:title], item[:source][:url] ].compact.join(" ")}"
      end
      if item[:credit]
        lines << "Credit: #{[ item[:credit][:name], item[:credit][:url] ].compact.join(" ")}, CC BY-SA 4.0"
      end
      lines << "Link: #{item[:url]}"
      lines.join("\n")
    end
  end
end
