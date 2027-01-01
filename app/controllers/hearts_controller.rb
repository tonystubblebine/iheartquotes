class HeartsController < ApplicationController
  # One heart per visitor per quote.
  def create
    @quote = Quote.find_by_slug_or_id!(params[:quote_slug])
    session[:heart_session] ||= SecureRandom.hex(16)

    @quote.hearts.find_or_create_by!(session_id: session[:heart_session]) do |heart|
      heart.ip_address = request.remote_ip
    end

    # A heart given on the home page keeps you there, on the same quote.
    destination = params[:from] == "home" ? root_path(quote: @quote.slug) : quote_path(@quote)
    redirect_to destination, notice: "Thanks for the love!", status: :see_other
  end
end
