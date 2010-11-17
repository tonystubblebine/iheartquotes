class TagsController < ApplicationController
  def index
    @tags = Tag.popular_tags(300)
  end

  def show
    @tag = Tag.find_by_name(params[:name])
    @popular = Fortune.find_popular_by_tag(@tag, 20).sort{|a,b| b.hearts.length <=> a.hearts.length}
    if @popular.length == 0
      @fortune = Fortune.find(:first,
                             :from => "fortunes, taggings, tags",
                             :conditions => [
                             "tags.name = ?
                              AND tag_id = tags.id
                              AND fortunes.id = taggable_id
                              AND taggable_type = ?",
                              @tag.name, Fortune.to_s])
    end
  end
end
