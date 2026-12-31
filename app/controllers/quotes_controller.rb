class QuotesController < ApplicationController
  # Top quotes, by hearts.
  def index
    @quotes = Quote.top.paginate(page: params[:page])
  end

  def show
    @quote = Quote.find_by_slug_or_id!(params[:slug])
    # Old permalinks used the numeric id; send those to the canonical URL.
    return redirect_to(quote_path(@quote, tag: params[:tag].presence), status: :moved_permanently) if @quote.slug != params[:slug]

    @source = params[:tag].presence || @quote.source
    @similar = @quote.similar(5).to_a
  end

  def random
    source = params[:tag].presence || params[:source]
    quote = Quote.random(source: source)
    if quote
      redirect_to quote_path(quote, tag: source.presence)
    else
      redirect_to root_path
    end
  end
end
