class HomeController < ApplicationController
  def index
    @tags = Tag.popular(150)
    # ?quote=<slug> keeps showing the quote you just hearted; otherwise a random short one.
    @quote = (Quote.find_by(slug: params[:quote]) if params[:quote].present?) || Quote.random(max_lines: 10)
    @noindex = params[:quote].present?
    # The featured quote changes on every visit, so it must not decide the page's title.
    @page_title = "Quotes, fortunes, anecdotes and quips"
    @page_description = "A collection of quotes, fortunes, anecdotes and quips: browse by author and topic, read the sources, and find your next favorite quote."
  end
end
