class SendBookingLifecycleNotificationsJob < ApplicationJob
  queue_as :default

  # Runs hourly. Handles three time-sensitive notification windows:
  #   - 24h before start_date  → start reminder
  #   - 2h before end_date     → equipment due soon
  #   - 1h after end_date      → equipment overdue (if not returned)
  def perform
    Rails.logger.info "=== Starting SendBookingLifecycleNotificationsJob ==="

    Company.where(deleted: false).find_each do |company|
      ActsAsTenant.with_tenant(company) do
        send_start_reminders
        send_equipment_due_reminders
        send_equipment_overdue_alerts
      end
    rescue => e
      Rails.logger.error "Error processing notifications for company #{company.id}: #{e.message}"
    end

    Rails.logger.info "=== SendBookingLifecycleNotificationsJob Complete ==="
  end

  private

  def send_start_reminders
    bookings = Booking.confirmed_or_paid
                      .where(deleted: false)
                      .where(start_reminder_sent_at: nil)
                      .where(start_date: 23.hours.from_now..25.hours.from_now)

    Rails.logger.info "  Sending #{bookings.count} start reminders..."

    bookings.find_each do |booking|
      BookingMailer.start_reminder(booking).deliver_later
      booking.update_column(:start_reminder_sent_at, Time.current)
      Rails.logger.info "  Sent start reminder for booking #{booking.reference_number}"
    rescue => e
      Rails.logger.error "  Failed start reminder for booking #{booking.id}: #{e.message}"
    end
  end

  def send_equipment_due_reminders
    bookings = Booking.confirmed_or_paid
                      .where(deleted: false)
                      .where(equipment_due_notified_at: nil)
                      .where(end_date: 1.hour.from_now..3.hours.from_now)

    Rails.logger.info "  Sending #{bookings.count} equipment due reminders..."

    bookings.find_each do |booking|
      BookingMailer.equipment_due_soon(booking).deliver_later
      booking.update_column(:equipment_due_notified_at, Time.current)
      Rails.logger.info "  Sent equipment due reminder for booking #{booking.reference_number}"
    rescue => e
      Rails.logger.error "  Failed equipment due reminder for booking #{booking.id}: #{e.message}"
    end
  end

  def send_equipment_overdue_alerts
    # Bookings whose end_date passed in the last 2 hours, not yet notified
    bookings = Booking.confirmed_or_paid
                      .where(deleted: false)
                      .where(equipment_overdue_notified_at: nil)
                      .where(end_date: 2.hours.ago..Time.current)

    Rails.logger.info "  Sending #{bookings.count} equipment overdue alerts..."

    bookings.find_each do |booking|
      # Skip if all line items have been returned
      next if all_items_returned?(booking)

      BookingMailer.equipment_overdue(booking).deliver_later
      booking.update_column(:equipment_overdue_notified_at, Time.current)
      Rails.logger.info "  Sent equipment overdue alert for booking #{booking.reference_number}"
    rescue => e
      Rails.logger.error "  Failed equipment overdue alert for booking #{booking.id}: #{e.message}"
    end
  end

  def all_items_returned?(booking)
    booking.booking_line_items.where(actual_return_date: nil).none?
  end
end
