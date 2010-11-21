class FortuneController < ApplicationController

  def rand
    params[:source] = params[:tag] if params[:tag]
    @fortune = Fortune.find_rand(params)
    return redirect_to :action => "show", :name => @fortune.short_name, :tag_list => params[:source]
  end

  def show
    if md = params[:name].match(/^(\d+)$/) 
      @fortune = Fortune.find(md[1])
      return redirect_to :action => "show", :name => @fortune.short_name
    end
    @fortune = Fortune.find_by_short_name(params[:name])
    @source = params[:tag_list] || @fortune.source
  rescue
    return redirect_to :action => "index"
  end

  def sources
    @genres = Fortune.get_genres
    return render "fortune/genre"
  end

  def tags

  end

  def list
    if params[:id] == "hot"
    else
      @title = "Top Quotes"
      @fortunes = Fortune.find_by_sql(
        "SELECT fortunes.id, fortunes.fortune, fortunes.short_name, count(fortune_id)
         FROM   fortunes, hearts
         WHERE  fortunes.id = fortune_id
         GROUP  BY fortune_id, fortunes.id, fortune, fortunes.short_name
         ORDER  BY count(fortunes.id) DESC
         LIMIT  50
        ")
    end
  end

  def index 
    @tags = Tag.popular_tags(150)
    @fortune = Fortune.find_rand(:max_lines => 10)
  end
end
