require "net/http"
require "nokogiri"

module Wikiquote
  # Reads a Wikimedia "pages-articles" XML dump (optionally bzip2-compressed), one
  # page at a time, without loading it all into memory.
  class Dump
    URL = "https://dumps.wikimedia.org/enwikiquote/latest/enwikiquote-latest-pages-articles.xml.bz2"
    USER_AGENT = "iheartquotes-import/1.0 (https://iheartquotes.com)"

    Page = Struct.new(:title, :ns, :redirect, :text)

    # Downloads the dump to +destination+ (following redirects) and returns it.
    def self.download(destination, url: URL, out: $stdout)
      uri = URI(url)
      6.times do
        Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", read_timeout: 120) do |http|
          http.request_get(uri, "User-Agent" => USER_AGENT) do |response|
            case response
            when Net::HTTPRedirection
              uri = URI.join(uri, response["location"])
              next
            when Net::HTTPSuccess
              expected = response["content-length"].to_i
              bytes = 0
              File.open(destination, "wb") do |file|
                response.read_body do |chunk|
                  file.write(chunk)
                  bytes += chunk.bytesize
                end
              end
              raise "download truncated (#{bytes} of #{expected} bytes)" if expected.positive? && bytes != expected

              out.puts "Downloaded #{bytes / 1_000_000} MB to #{destination}"
              return destination
            else
              raise "download failed: #{response.code} #{response.message}"
            end
          end
        end
      end
      raise "too many redirects"
    end

    # Yields each Page. +source+ is a path (.xml or .xml.bz2) or an IO.
    def self.each_page(source, &block)
      return enum_for(:each_page, source) unless block

      if source.respond_to?(:read)
        parse(source, &block)
      elsif source.to_s.end_with?(".bz2")
        IO.popen([ "bzcat", source.to_s ], "rb") { |io| parse(io, &block) }
      else
        File.open(source, "rb") { |io| parse(io, &block) }
      end
    end

    def self.parse(io, &block)
      Nokogiri::XML::SAX::Parser.new(Handler.new(&block)).parse(io)
    end

    class Handler < Nokogiri::XML::SAX::Document
      def initialize(&block)
        super()
        @block = block
      end

      def start_element(name, _attrs = [])
        case name
        when "page" then @page = Page.new(+"", +"", false, +"")
        when "redirect" then @page&.redirect = true
        when "title", "ns", "text" then @field = name if @page
        end
      end

      def characters(string)
        return unless @field

        case @field
        when "title" then @page.title << string
        when "ns" then @page.ns << string
        when "text" then @page.text << string
        end
      end

      def cdata_block(string)
        characters(string)
      end

      def end_element(name)
        @field = nil if %w[title ns text].include?(name)
        return unless name == "page" && @page

        @block.call(@page)
        @page = nil
      end
    end
  end
end
