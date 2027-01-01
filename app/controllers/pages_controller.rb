class PagesController < ApplicationController
  def terms
    @page_title = "Terms of use and copyright"
    @page_description = "The terms for using I Heart Quotes, its API and its MCP server, how quotes are credited, and how to send a copyright takedown notice."
    @contact_email = Rails.configuration.x.contact_email
  end
end
