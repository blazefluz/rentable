class BookingMailer < ApplicationMailer
  default from: 'bookings@rentable.app'

  # Send booking confirmation email
  def confirmation(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @start_date = booking.start_date.strftime('%B %d, %Y')
    @end_date = booking.end_date.strftime('%B %d, %Y')
    @total_price = booking.total_price.format
    @line_items = booking.booking_line_items.includes(:bookable)

    mail(
      to: booking.customer_email,
      subject: "Booking Confirmation - #{@reference_number}"
    )
  end

  # Send payment success email
  def payment_success(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @start_date = booking.start_date.strftime('%B %d, %Y')
    @end_date = booking.end_date.strftime('%B %d, %Y')
    @total_price = booking.total_price.format
    @line_items = booking.booking_line_items.includes(:bookable)

    mail(
      to: booking.customer_email,
      subject: "Payment Received - #{@reference_number}"
    )
  end

  # Send booking reminder email (2 days before start)
  def reminder(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @start_date = booking.start_date.strftime('%B %d, %Y at %I:%M %p')
    @end_date = booking.end_date.strftime('%B %d, %Y at %I:%M %p')
    @delivery_start = booking.delivery_start_date&.strftime('%B %d, %Y at %I:%M %p')
    @venue = booking.venue_location&.name
    @line_items = booking.booking_line_items.includes(:bookable)

    mail(
      to: booking.customer_email,
      subject: "Reminder: Your booking starts in 2 days - #{@reference_number}"
    )
  end

  # Send invoice ready email
  def invoice_ready(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @total_price = booking.total_price.format
    @total_paid = Money.new(booking.total_payments_received, booking.total_price_currency).format
    @balance_due = Money.new(booking.balance_due, booking.total_price_currency).format

    mail(
      to: booking.customer_email,
      subject: "Invoice Ready - #{@reference_number}"
    )
  end

  # Send payment received notification
  def payment_received(booking, payment)
    @booking = booking
    @payment = payment
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @payment_amount = payment.amount.format
    @payment_date = payment.payment_date&.strftime('%B %d, %Y')
    @balance_due = Money.new(booking.balance_due, booking.total_price_currency).format

    mail(
      to: booking.customer_email,
      subject: "Payment Received - #{@payment_amount} - #{@reference_number}"
    )
  end

  # Send booking cancellation email
  def cancellation(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @start_date = booking.start_date.strftime('%B %d, %Y')
    @end_date = booking.end_date.strftime('%B %d, %Y')

    mail(
      to: booking.customer_email,
      subject: "Booking Cancelled - #{@reference_number}"
    )
  end

  # Send 24-hour start reminder
  def start_reminder(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @start_date = booking.start_date.strftime('%B %d, %Y at %I:%M %p')
    @end_date = booking.end_date.strftime('%B %d, %Y at %I:%M %p')
    @venue = booking.venue_location&.name
    @line_items = booking.booking_line_items.includes(:bookable)

    mail(
      to: booking.customer_email,
      subject: "Your rental starts tomorrow - #{@reference_number}"
    )
  end

  # Send 2-hour equipment due reminder
  def equipment_due_soon(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @end_date = booking.end_date.strftime('%B %d, %Y at %I:%M %p')
    @line_items = booking.booking_line_items.includes(:bookable)

    mail(
      to: booking.customer_email,
      subject: "Equipment due back in 2 hours - #{@reference_number}"
    )
  end

  # Send overdue equipment alert (1h after end_date)
  def equipment_overdue(booking)
    @booking = booking
    @customer_name = booking.customer_name
    @reference_number = booking.reference_number
    @end_date = booking.end_date.strftime('%B %d, %Y at %I:%M %p')
    @hours_overdue = ((Time.current - booking.end_date) / 1.hour).round
    @line_items = booking.booking_line_items.includes(:bookable)

    mail(
      to: booking.customer_email,
      subject: "OVERDUE: Equipment not returned - #{@reference_number}"
    )
  end

  # Send damage found notification after checkin inspection
  def damage_found(inspection)
    @inspection    = inspection
    @booking       = inspection.booking
    @customer_name = @booking.customer_name
    @reference_number = @booking.reference_number
    @damaged_items = inspection.inspection_items.select(&:damage_found?)
    @inspection_id = inspection.id

    mail(
      to: @booking.customer_email,
      subject: "Damage noted on return - #{@reference_number}"
    )
  end

  # Send invoice overdue notification
  def invoice_overdue(invoice)
    @invoice = invoice
    @booking = invoice.booking
    @customer_name = @booking.customer_name
    @invoice_number = invoice.invoice_number
    @due_date = invoice.due_date.strftime('%B %d, %Y')
    @days_overdue = (Date.today - invoice.due_date).to_i
    @balance_due = Money.new(invoice.balance_cents, invoice.balance_currency).format

    mail(
      to: @booking.customer_email,
      subject: "Invoice Overdue - #{@invoice_number}"
    )
  end
end
