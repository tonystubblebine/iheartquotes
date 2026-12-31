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
    created = 0

    File.read(path, encoding: "UTF-8").split(/^%\s*$/).each do |text|
      next if text.strip.empty?

      quote = Quote.new(body: text.strip + "\n", source: source)
      quote.tag_list = source
      created += 1 if quote.save
    end
    puts "Imported #{created} quotes from #{path}."
  end
end

namespace :quotes do
  desc "Compute Voyage embeddings for quotes that don't have one (needs VOYAGE_API_KEY). Safe to re-run."
  task embed: :environment do
    total = Quote.unembedded.count
    puts "Embedding #{total} quotes with #{VoyageClient::MODEL} (#{VoyageClient::DIMENSIONS} dimensions)..."
    Quote.embed_missing! { |done| puts "  #{done}/#{total}" if (done % 1000).zero? || done == total }
    puts "Done."
  end
end
