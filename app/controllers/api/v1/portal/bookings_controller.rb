class Api::V1::Portal::BookingsController < Api::V1::Portal::ApplicationController
  before_action :set_booking, only: [:show, :cancel]

  def index
    bookings = current_client.bookings
                             .where(deleted: [false, nil])
                             .order(created_at: :desc)
    render json: { bookings: bookings.map { |b| booking_json(b) } }
  end

  def show
    render json: { booking: booking_json(@booking) }
  end

  def create
    booking = current_client.bookings.new(booking_params)
    booking.customer_name = current_portal_user.full_name if booking.respond_to?(:customer_name=)
    booking.customer_email = current_portal_user.email if booking.respond_to?(:customer_email=)

    if booking.save
      render json: { booking: booking_json(booking) }, status: :created
    else
      render json: { errors: booking.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def cancel
    if @booking.respond_to?(:cancel!) && @booking.can_cancel?
      @booking.cancel!
      render json: { booking: booking_json(@booking) }
    elsif @booking.update(status: :cancelled)
      render json: { booking: booking_json(@booking) }
    else
      render json: { errors: @booking.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def set_booking
    @booking = current_client.bookings.find(params[:id])
  end

  def booking_params
    params.require(:booking).permit(:start_date, :end_date, :notes, :venue_location_id)
  end

  def booking_json(booking)
    {
      id: booking.id,
      status: booking.status,
      start_date: booking.start_date,
      end_date: booking.end_date,
      total: booking.respond_to?(:grand_total) ? booking.grand_total&.format : nil,
      notes: booking.notes,
      created_at: booking.created_at
    }
  end
end
