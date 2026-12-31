# Loads the original site's quotes (about 56,000) the first time through.
# Safe to re-run: it does nothing once there are quotes.
unless Quote.exists?
  result = LegacyDumpImporter.new(Rails.root.join("db/legacy/mysql_dump_2006.sql")).import!
  puts "Imported #{result.quotes} quotes, #{result.tags} tags, #{result.hearts} hearts."
  QuoteDeduplicator.new(apply: true).call
end
