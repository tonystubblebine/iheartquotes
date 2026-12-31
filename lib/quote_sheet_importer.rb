require "csv"
require "net/http"

# Imports quotes from a CSV (normally a Google Sheet exported as CSV) with a
# passage column and, optionally, a citation title and URL:
#
#   Passage,Story,URL
#   "Attention is not merit.","The State of Medium",https://medium.com/p/f633e21a172a
#
# Safe to re-run as the sheet grows: new passages are added; a passage that is
# already in the database (matched by its text_key) has its citation updated.
class QuoteSheetImporter
  class Error < StandardError; end

  Result = Struct.new(:created, :updated, :unchanged, :skipped, :problems, keyword_init: true)

  COLUMNS = {
    body: %w[passage quote text body],
    citation_title: %w[story title citation_title citation],
    citation_url: %w[url link citation_url]
  }.freeze

  # Accepts a full Google Sheets URL or just the sheet id.
  def self.sheet_id(value)
    value.to_s[%r{/d/([\w-]+)}, 1] || value.to_s.strip.presence
  end

  # Downloads the sheet as CSV. The sheet must be shared as "Anyone with the link".
  def self.fetch(sheet, gid: nil, redirects: 5)
    id = sheet_id(sheet) or raise Error, "no sheet given"
    uri = URI("https://docs.google.com/spreadsheets/d/#{id}/export?format=csv#{"&gid=#{gid}" if gid.present?}")
    (redirects + 1).times do
      response = Net::HTTP.get_response(uri)
      case response
      when Net::HTTPSuccess then return response.body.force_encoding("UTF-8")
      when Net::HTTPRedirection then uri = URI.join(uri, response["location"])
      else raise Error, "Google returned #{response.code}. Is the sheet shared as 'Anyone with the link'?"
      end
    end
    raise Error, "too many redirects"
  end

  def initialize(csv_text, source:)
    @csv = csv_text.to_s.delete_prefix("﻿")
    @source = source
  end

  def import!
    table = CSV.parse(@csv, headers: true)
    columns = find_columns(table.headers)
    result = Result.new(created: 0, updated: 0, unchanged: 0, skipped: 0, problems: [])

    table.each.with_index(2) do |row, line|
      attrs = { body: row[columns[:body]].to_s.gsub(/\r\n?/, "\n").strip,
                citation_title: columns[:citation_title] && row[columns[:citation_title]].to_s.strip.presence,
                citation_url: columns[:citation_url] && row[columns[:citation_url]].to_s.strip.presence }
      if attrs[:body].blank?
        result.skipped += 1
      else
        import_row(attrs, line, result)
      end
    end
    result
  end

  private

  def find_columns(headers)
    normalized = headers.map { |h| h.to_s.strip.downcase.tr(" ", "_") }
    columns = COLUMNS.transform_values { |names| normalized.index { |h| names.include?(h) }&.then { |i| headers[i] } }
    raise Error, "no Passage column found (headers: #{headers.compact.join(', ')})" unless columns[:body]

    columns
  end

  def import_row(attrs, line, result)
    quote = Quote.find_by(text_key: Quote.text_key(attrs[:body]))
    if quote
      changes = attrs.slice(:citation_title, :citation_url).compact.reject { |k, v| quote[k] == v }
      if changes.empty?
        result.unchanged += 1
      elsif quote.update(changes)
        result.updated += 1
      else
        problem(result, line, quote)
      end
    else
      quote = Quote.new(attrs.merge(source: @source))
      quote.tag_list = @source
      quote.save ? result.created += 1 : problem(result, line, quote)
    end
  end

  def problem(result, line, quote)
    result.skipped += 1
    result.problems << "row #{line}: #{quote.errors.full_messages.to_sentence}"
  end
end
