class TagsController < ApplicationController
  def index
    @tags = Tag.popular_tags(300)
  end

  def show
    @tag = Tag.find_by_name(params[:name])

    @popular = Fortune.paginate(:page => params[:page], :order => "score DESC", :conditions => ["tag_id = ?", @tag.id], :joins => :taggings)
  end
end
