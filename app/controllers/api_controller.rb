class ApiController < ApplicationController
  layout nil

  def index
    @genres = Fortune.get_genres
    render :layout => "application"
  end

  def random
    @fortune = Fortune.find_rand(params)
    if params[:format] == "js"
      # No good content-type for javascript:
      # http://annevankesteren.nl/2005/02/javascript-mime-type
      return render "api/random_js"
    elsif params[:format] == "mozes"
      @headers["Content-Type"] = "text/xml"
      params[:max_characters] = 90
      @fortune = Fortune.find_rand(params)
      return render "api/random_mozes"
    elsif params[:format] == "json"
      #@headers["Content-Type"] = "text/json"
      return render :text => @fortune.to_json
    elsif params[:format] == "html"
      #@font = params[:font_family] || "Oldtown, Comic Sans, fantasy, Helvetica"
      @font = params[:font_family] || "Georgia, serif"
      @width = params[:width] || 580
      @height = params[:height] || 75
      @color = params[:font_color] || "#000"
      @background = params[:background] || "#c5c5ff"
      return render( :template => "api/random_html")
    else
      headers["Content-Type"] = "text/plain"
    end
  end

  def list
  end
end
