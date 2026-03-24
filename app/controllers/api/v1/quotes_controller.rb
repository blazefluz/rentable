class Api::V1::QuotesController < ApplicationController
  before_action :set_quote, only: [:show, :update, :destroy, :accept, :decline, :convert, :generate_pdf, :email]
  before_action :set_booking, only: [:create], if: -> { params[:booking_id].present? }

  # GET /api/v1/quotes
  def index
    @quotes = Quote.active

    # Filter by booking
    @quotes = @quotes.where(booking_id: params[:booking_id]) if params[:booking_id].present?

    # Filter by status
    @quotes = @quotes.by_status(params[:status]) if params[:status].present?

    # Filter pending quotes
    @quotes = @quotes.pending if params[:pending] == 'true'

    # Filter expired quotes
    @quotes = @quotes.expired_quotes if params[:expired] == 'true'

    render json: @quotes.as_json(
      include: {
        booking: { only: [:id, :reference_number, :customer_name, :start_date, :end_date] }
      },
      methods: [:expired?]
    )
  end

  # GET /api/v1/quotes/:id
  def show
    render json: @quote.as_json(
      include: {
        booking: {
          only: [:id, :reference_number, :customer_name, :customer_email, :customer_phone, :start_date, :end_date],
          include: {
            booking_line_items: {
              only: [:id, :quantity, :days, :price_cents, :price_currency, :discount_percent],
              include: {
                bookable: { only: [:id, :name] }
              },
              methods: [:line_total]
            }
          }
        }
      },
      methods: [:expired?]
    )
  end

  # POST /api/v1/quotes
  def create
    @quote = Quote.new(quote_params)
    @quote.booking = @booking if @booking
    @quote.company = ActsAsTenant.current_tenant

    # Set default valid_until if not provided
    @quote.valid_until ||= 30.days.from_now.to_date

    if @quote.save
      render json: {
        success: true,
        message: 'Quote created successfully',
        quote: @quote
      }, status: :created
    else
      render json: {
        success: false,
        errors: @quote.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # PATCH /api/v1/quotes/:id
  def update
    if @quote.update(quote_params)
      render json: {
        success: true,
        message: 'Quote updated successfully',
        quote: @quote
      }
    else
      render json: {
        success: false,
        errors: @quote.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/quotes/:id
  def destroy
    @quote.soft_delete!
    render json: {
      success: true,
      message: 'Quote deleted successfully'
    }
  end

  # POST /api/v1/quotes/:id/accept
  def accept
    if @quote.accept!
      render json: {
        success: true,
        message: 'Quote accepted successfully',
        quote: @quote
      }
    else
      render json: {
        success: false,
        error: 'Quote cannot be accepted (may be expired)'
      }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/quotes/:id/decline
  def decline
    if @quote.decline!(reason: params[:reason])
      render json: {
        success: true,
        message: 'Quote declined',
        quote: @quote
      }
    else
      render json: {
        success: false,
        errors: @quote.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/quotes/:id/convert
  def convert
    if @quote.convert_to_booking!
      render json: {
        success: true,
        message: 'Quote converted to booking successfully',
        quote: @quote
      }
    else
      render json: {
        success: false,
        error: 'Quote must be accepted before converting'
      }, status: :unprocessable_entity
    end
  end

  # GET /api/v1/quotes/:id/generate_pdf
  def generate_pdf
    begin
      pdf = @quote.generate_pdf!

      send_data pdf,
        filename: "quote_#{@quote.quote_number}.pdf",
        type: 'application/pdf',
        disposition: params[:preview] == 'true' ? 'inline' : 'attachment'
    rescue => e
      render json: {
        success: false,
        error: "Failed to generate PDF: #{e.message}"
      }, status: :internal_server_error
    end
  end

  # POST /api/v1/quotes/:id/email
  def email
    begin
      pdf = @quote.generate_pdf!

      # Send email with PDF attachment
      BookingMailer.quote_ready(@quote).tap do |mail|
        mail.attachments["quote_#{@quote.quote_number}.pdf"] = pdf
      end.deliver_later

      # Mark as sent
      @quote.mark_as_sent!

      render json: {
        success: true,
        message: "Quote emailed to #{@quote.booking.customer_email}",
        sent_at: Time.current
      }
    rescue => e
      render json: {
        success: false,
        error: "Failed to email quote: #{e.message}"
      }, status: :internal_server_error
    end
  end

  private

  def set_quote
    @quote = Quote.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Quote not found' }, status: :not_found
  end

  def set_booking
    @booking = Booking.find(params[:booking_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Booking not found' }, status: :not_found
  end

  def quote_params
    params.require(:quote).permit(
      :booking_id, :valid_until, :notes, :terms, :status
    )
  end
end
