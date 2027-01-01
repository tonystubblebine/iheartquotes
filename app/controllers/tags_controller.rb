class TagsController < ApplicationController
  def index
    @tags = Tag.popular(300)
    @page_title = "Quote categories"
    @page_description = "Browse quotes by author and topic."
  end

  def show
    @tag = Tag.find_by!(name: params[:name])
    @quotes = @tag.quotes.top.paginate(page: params[:page])
    @tag_author = Quote.where(source: @tag.name).where.not(author: nil).pick(:author)
    @tag_heading = @tag_author ? "Quotes by #{@tag_author}" : "#{@tag.display_name.titleize} quotes"
    @noindex = @quotes.current_page > 1 || @quotes.total_entries < Rails.configuration.x.min_indexable_tag_quotes
  end
end
