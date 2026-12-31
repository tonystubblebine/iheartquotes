class HomeController < ApplicationController
  def index
    @tags = Tag.popular(150)
    @quote = Quote.random(max_lines: 10)
  end
end
