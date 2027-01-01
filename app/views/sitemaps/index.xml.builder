xml.instruct!
xml.sitemapindex xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  @files.each do |kind, page|
    xml.sitemap { xml.loc sitemap_file_url(kind: kind, page: page, format: :xml) }
  end
end
