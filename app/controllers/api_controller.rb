class ApiController < ApplicationController
  # A public, read-only API that other sites call (including via <script> tags).
  skip_forgery_protection

  # Scripts and embeds call this from other hostnames (including the old
  # www.iheartquotes.com), and many don't follow redirects. Serve them directly;
  # the links in the response still use the canonical host.
  skip_before_action :redirect_to_canonical_host, only: :random

  # Widget styling arrives from the query string and ends up in a <style> block,
  # so only plain CSS values are let through.
  CSS_FONT = /\A[\w\s,'"-]+\z/
  CSS_COLOR = /\A#?\w+\z/
  CSS_LENGTH = /\A\d+(px|em|%)?\z/

  def index
    @genres = Quote.genres
  end

  def random
    @quote = Quote.random(**params.slice(:source, :max_lines, :min_lines, :max_characters, :min_characters).permit!.to_h.symbolize_keys)
    return head(:not_found) unless @quote

    permalink = quote_url(@quote)
    case params[:format]
    when "json"
      render json: @quote.as_api_json(permalink)
    when "js"
      link = helpers.link_to(helpers.quote_html_inline(@quote.body), permalink)
      render js: %(document.write("#{helpers.escape_javascript(link)}");)
    when "html"
      @font = css_param(:font_family, CSS_FONT, "Georgia, serif")
      @color = css_param(:font_color, CSS_COLOR, "#000")
      @width = css_param(:width, CSS_LENGTH, "580")
      @height = css_param(:height, CSS_LENGTH, "75")
      @permalink = permalink
      render :widget, layout: false, formats: :html
    else
      render plain: plain_text(permalink)
    end
  end

  private

  def css_param(key, pattern, default)
    value = params[key].to_s
    value = "#{value}px" if pattern == CSS_LENGTH && value.match?(/\A\d+\z/)
    value.match?(pattern) ? value : default
  end

  def plain_text(permalink)
    lines = [ @quote.body.rstrip ]
    footer = []
    footer << "[#{@quote.source}]" unless %w[0 false].include?(params[:show_source]) || @quote.source.blank?
    footer << permalink unless %w[0 false].include?(params[:show_permalink])
    lines << footer.join(" ") if footer.any?
    lines.join("\n") + "\n"
  end
end
