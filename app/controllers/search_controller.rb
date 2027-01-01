# Search: categories whose name matches exactly come first, then up to 100 quotes that
# contain the words, in order.
class SearchController < ApplicationController
  MAX_QUOTES = 100
  MIN_LENGTH = 2

  def index
    @query = params[:q].to_s.squish.first(100)
    @page_title = @query.present? ? "Search: #{@query}" : "Search"
    @noindex = true
    return if @query.length < MIN_LENGTH

    @category = Tag.exact(@query)
    @category_count = @category&.taggings&.count
    find_quotes
  end

  private

  # A very common word ("the") matches most of the collection; give up rather than hold the database.
  def find_quotes
    found = Quote.transaction do
      Quote.connection.execute("SET LOCAL statement_timeout = '4s'")
      Quote.search(@query, limit: MAX_QUOTES + 1).to_a
    end
    @more = found.size > MAX_QUOTES
    @quotes = found.first(MAX_QUOTES)
  rescue ActiveRecord::QueryCanceled
    @too_broad = true
    @quotes = []
  end
end
