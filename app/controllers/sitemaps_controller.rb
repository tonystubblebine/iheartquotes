# XML sitemaps for search engines, listing only the pages we want indexed: the static pages,
# category pages with enough quotes, and quotes that are indexable (see Quote.indexable).
# Split into files of at most 45,000 URLs (the limit is 50,000).
class SitemapsController < ApplicationController
  PER_FILE = 45_000

  def index
    @files = [ [ "pages", 1 ] ] + files("tags", tag_scope.count) + files("quotes", Quote.indexable.count)
    expires_in 1.hour, public: true
    render formats: :xml
  end

  def show
    page = params[:page].to_i
    offset = (page - 1) * PER_FILE
    @urls =
      case params[:kind]
      when "pages"
        page == 1 ? static_pages : []
      when "tags"
        tag_scope.order(:id).offset(offset).limit(PER_FILE).pluck(:name, :updated_at).map { |name, at| [ tag_url(name), at ] }
      when "quotes"
        Quote.indexable.order(:id).offset(offset).limit(PER_FILE).pluck(:slug, :updated_at).map { |slug, at| [ quote_url(slug), at ] }
      end
    return head(:not_found) if page < 1 || @urls.blank?

    expires_in 1.hour, public: true
    render formats: :xml
  end

  private

  def tag_scope
    minimum = Rails.configuration.x.min_indexable_tag_quotes
    Tag.where(id: Tagging.group(:tag_id).having("COUNT(*) >= ?", minimum).select(:tag_id))
  end

  def static_pages
    [ root_url, quotes_url, tags_url, api_docs_url ].map { |url| [ url, nil ] }
  end

  def files(kind, count)
    Array.new((count.to_f / PER_FILE).ceil) { |i| [ kind, i + 1 ] }
  end
end
