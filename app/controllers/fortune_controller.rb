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

  # POST /big_cms/pages
  # POST /big_cms/pages.xml
  def create
    @fortune = Fortune.new(params[:fortune])
    respond_to do |format|
      if @fortune.save
        format.html { redirect_to("/", :notice => 'Fortune was successfully created.') }
        format.xml  { render :xml => @fortune, :status => :created, :location => @fortune }
      else
        format.html { redirect_to("/", :notice => 'Errors.') }
        format.xml  { render :xml => @fortune.errors, :status => :unprocessable_entity }
      end
    end
  end

  def sources
    @genres = Fortune.get_genres
    return render "fortune/genre"
  end

  def tags

  end

  def list
    @fortunes = Fortune.paginate(:page => params[:page], :order => "score DESC")
  end

  def index 
    @tags = Tag.popular_tags(150)
    @fortune = Fortune.find_rand(:max_lines => 10)
  end
end
