class HomeController < ApplicationController
  def index
    @tags = Tag.popular(150)
    @quote = Quote.random(max_lines: 10)
    # The featured quote changes on every visit, so it must not decide the page's title.
    @page_title = "Quotes, fortunes, anecdotes and quips"
    @page_description = "A collection of quotes, fortunes, anecdotes and quips: browse by author and topic, read the sources, and find your next favorite quote."
  end
end
