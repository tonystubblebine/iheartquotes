namespace :quotes do
  desc "Import quotes, tags and hearts from the original MySQL dump (db/legacy/mysql_dump_2006.sql)"
  task :import_legacy, [ :path ] => :environment do |_t, args|
    path = args[:path] || Rails.root.join("db/legacy/mysql_dump_2006.sql")
    abort "Refusing to import: the quotes table is not empty." if Quote.exists?

    result = LegacyDumpImporter.new(path).import!
    puts "Imported #{result.quotes} quotes, #{result.tags} tags, #{result.taggings} taggings, #{result.hearts} hearts."
  end

  desc "Import a Unix fortune file (quotes separated by lines containing only %); the source is the file name"
  task :import_fortune_file, [ :path ] => :environment do |_t, args|
    path = args[:path] or abort "usage: rails quotes:import_fortune_file[path/to/file]"
    source = File.basename(path).tr("-", "_")
    created = skipped = 0

    File.read(path, encoding: "UTF-8").split(/^%\s*$/).each do |text|
      next if text.strip.empty?

      quote = Quote.new(body: text.strip + "\n", source: source)
      quote.tag_list = source
      if quote.save
        created += 1
      else
        skipped += 1
      end
    end
    puts "Imported #{created} quotes from #{path}; skipped #{skipped} that were invalid or already existed."
  end
end

namespace :quotes do
  desc "Compute Voyage embeddings for quotes that don't have one (needs VOYAGE_API_KEY). Safe to re-run."
  task embed: :environment do
    total = Quote.unembedded.count
    puts "Embedding #{total} quotes with #{VoyageClient::MODEL} (#{VoyageClient::DIMENSIONS} dimensions, half precision)..."
    Quote.embed_missing! { |done| puts "  #{done}/#{total}" if (done % 1000).zero? || done == total }
    puts "Done."
  end
end

namespace :quotes do
  desc "Merge copies of the same quote (dry run unless APPLY=1)"
  task dedupe: :environment do
    QuoteDeduplicator.new(apply: ENV["APPLY"] == "1").call
  end
end

namespace :quotes do
  desc "Import quotes from a Google Sheet (QUOTES_SHEET=url-or-id) or a CSV file (FILE=path). Optional: SOURCE=name (default coachtony)"
  task import_sheet: :environment do
    csv =
      if ENV["FILE"].present?
        File.read(ENV["FILE"], encoding: "UTF-8")
      elsif ENV["QUOTES_SHEET"].present?
        QuoteSheetImporter.fetch(ENV["QUOTES_SHEET"], gid: ENV["QUOTES_SHEET_GID"])
      else
        abort "Set QUOTES_SHEET to the sheet's URL or id (or FILE to a CSV path)."
      end

    result = QuoteSheetImporter.new(csv, source: ENV.fetch("SOURCE", "coachtony")).import!
    puts "Added #{result.created}, updated #{result.updated}, unchanged #{result.unchanged}, skipped #{result.skipped}."
    result.problems.each { |problem| puts "  #{problem}" }

    if result.created.positive? && ENV["VOYAGE_API_KEY"].present?
      puts "Embedding the new quotes..."
      Quote.embed_missing!
    elsif result.created.positive?
      puts "Run quotes:embed (needs VOYAGE_API_KEY) to embed the new quotes."
    end
  end
end

namespace :wikiquote do
  desc "Import quotes from Wikiquote's dump (FILE=path or download; DRY_RUN=1 to only count; LIMIT=n)"
  task import: :environment do
    ActiveRecord::Base.logger = nil
    file = ENV["FILE"].presence
    unless file
      file = Rails.root.join("tmp/wikiquote-dump.xml.bz2").to_s
      Wikiquote::Dump.download(file) unless File.exist?(file) && ENV["REUSE"] == "1"
    end

    dry = ENV["DRY_RUN"] == "1"
    started = Time.now
    stats = Wikiquote::Importer.new(file, dry_run: dry, limit: ENV["LIMIT"]&.to_i).call
    puts "#{dry ? 'Would import' : 'Imported'} #{stats.imported} quotes (#{stats.by_person_page} from person pages, " \
         "#{stats.with_citation} with a source line) and #{stats.tags_created} new categories in #{(Time.now - started).round}s."
    puts "Skipped: #{stats.already_here} already on the site, #{stats.duplicates} duplicates, #{stats.rejected} failed the quality filters " \
         "(of #{stats.candidates} candidates on #{stats.pages} pages)."
    puts "New quotes have no embeddings yet: run quotes:embed when ready." unless dry
  end
end

namespace :quotes do
  desc "Build the HNSW vector index for \"More like this\" (slow on a big collection; reads stay fast, writes wait)"
  task index_embeddings: :environment do
    puts "Building the vector index..."
    started = Time.now
    ActiveRecord::Base.connection.execute(
      "CREATE INDEX IF NOT EXISTS index_quotes_on_embedding ON quotes USING hnsw (embedding halfvec_cosine_ops)"
    )
    puts "Done in #{(Time.now - started).round}s."
  end

  desc "Drop the HNSW vector index (do this before embedding many quotes: every write updates it)"
  task drop_embedding_index: :environment do
    ActiveRecord::Base.connection.execute("DROP INDEX IF EXISTS index_quotes_on_embedding")
    puts "Dropped."
  end
end
