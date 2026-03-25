class SendBookingConfirmedNotificationJob < ApplicationJob
  queue_as :default

  # Triggered by Booking model after_commit when status transitions to confirmed.
  # Sends the confirmation email exactly once per booking.
  def perform(booking_id)
    booking = Booking.unscoped.find_by(id: booking_id)
    return unless booking
    return unless booking.status_confirmed?
    return if booking.booking_confirmed_email_sent_at.present?

    ActsAsTenant.with_tenant(booking.company) do
      BookingMailer.confirmation(booking).deliver_now
      booking.update_column(:booking_confirmed_email_sent_at, Time.current)
      Rails.logger.info "Sent booking confirmation email for booking #{booking.reference_number}"
    end
  rescue => e
    Rails.logger.error "Failed to send confirmation email for booking #{booking_id}: #{e.message}"
    raise
  end
end
