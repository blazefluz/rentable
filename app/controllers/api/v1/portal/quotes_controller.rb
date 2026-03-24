class Api::V1::Portal::QuotesController < Api::V1::Portal::ApplicationController
  before_action :set_quote, only: [:show, :accept, :decline]

  def index
    quotes = Quote.joins(:booking).where(bookings: { client_id: current_client.id })
    render json: { quotes: quotes.map { |q| quote_json(q) } }
  end

  def show
    render json: { quote: quote_json(@quote) }
  end

  def accept
    if @quote.respond_to?(:accept!)
      @quote.accept!
      render json: { quote: quote_json(@quote) }
    else
      render json: { error: 'Cannot accept this quote' }, status: :unprocessable_entity
    end
  end

  def decline
    if @quote.respond_to?(:decline!)
      @quote.decline!(reason: params[:reason])
      render json: { quote: quote_json(@quote) }
    else
      render json: { error: 'Cannot decline this quote' }, status: :unprocessable_entity
    end
  end

  private

  def set_quote
    @quote = Quote.joins(:booking).where(bookings: { client_id: current_client.id }).find(params[:id])
  end

  def quote_json(quote)
    {
      id: quote.id,
      status: quote.status,
      total: quote.respond_to?(:total) ? quote.total&.format : nil,
      expires_at: quote.respond_to?(:valid_until) ? quote.valid_until : nil,
      created_at: quote.created_at
    }
  end
end
