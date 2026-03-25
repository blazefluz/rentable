class AddNotificationTrackingColumns < ActiveRecord::Migration[7.1]
  def change
    # Booking lifecycle notification tracking
    add_column :bookings, :booking_confirmed_email_sent_at, :datetime
    add_column :bookings, :start_reminder_sent_at, :datetime
    add_column :bookings, :equipment_due_notified_at, :datetime
    add_column :bookings, :equipment_overdue_notified_at, :datetime

    # Invoice overdue notification tracking
    add_column :invoices, :overdue_notified_at, :datetime

    # Partial indexes for efficient job queries
    add_index :bookings, :start_reminder_sent_at,
              where: "start_reminder_sent_at IS NULL AND deleted = false",
              name: "idx_bookings_start_reminder_unsent"
    add_index :bookings, :equipment_due_notified_at,
              where: "equipment_due_notified_at IS NULL AND deleted = false",
              name: "idx_bookings_equipment_due_unsent"
    add_index :bookings, :equipment_overdue_notified_at,
              where: "equipment_overdue_notified_at IS NULL AND deleted = false",
              name: "idx_bookings_equipment_overdue_unsent"
    add_index :invoices, :overdue_notified_at,
              where: "overdue_notified_at IS NULL AND deleted = false",
              name: "idx_invoices_overdue_unsent"
  end
end
