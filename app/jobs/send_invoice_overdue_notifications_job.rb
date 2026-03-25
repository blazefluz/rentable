class SendInvoiceOverdueNotificationsJob < ApplicationJob
  queue_as :default

  # Runs daily. Sends a one-time overdue notice for invoices that are
  # 1+ day past due_date and have not yet been notified.
  def perform
    Rails.logger.info "=== Starting SendInvoiceOverdueNotificationsJob ==="

    Company.where(deleted: false).find_each do |company|
      ActsAsTenant.with_tenant(company) do
        send_overdue_notices
      end
    rescue => e
      Rails.logger.error "Error processing invoice overdue notices for company #{company.id}: #{e.message}"
    end

    Rails.logger.info "=== SendInvoiceOverdueNotificationsJob Complete ==="
  end

  private

  def send_overdue_notices
    overdue_invoices = Invoice
      .active
      .where('due_date < ?', Date.today)
      .where(status: [Invoice.statuses[:sent], Invoice.statuses[:viewed], Invoice.statuses[:partially_paid]])
      .where(overdue_notified_at: nil)

    Rails.logger.info "  Sending #{overdue_invoices.count} invoice overdue notices..."

    overdue_invoices.find_each do |invoice|
      BookingMailer.invoice_overdue(invoice).deliver_later
      invoice.update_column(:overdue_notified_at, Time.current)
      # Promote status to :overdue if not already
      invoice.update_column(:status, Invoice.statuses[:overdue]) unless invoice.status_overdue?
      Rails.logger.info "  Sent overdue notice for invoice #{invoice.invoice_number}"
    rescue => e
      Rails.logger.error "  Failed overdue notice for invoice #{invoice.id}: #{e.message}"
    end
  end
end
