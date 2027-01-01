xml.instruct!
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  @urls.each do |loc, updated_at|
    xml.url do
      xml.loc loc
      xml.lastmod updated_at.utc.iso8601 if updated_at
    end
  end
end
