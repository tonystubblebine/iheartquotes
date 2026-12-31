class TagsController < ApplicationController
  def index
    @tags = Tag.popular(300)
  end

  def show
    @tag = Tag.find_by!(name: params[:name])
    @quotes = @tag.quotes.top.paginate(page: params[:page])
  end
end
