class Api::V1::Portal::InvoicesController < Api::V1::Portal::ApplicationController
  before_action :set_invoice, only: [:show, :download]

  def index
    invoices = Invoice.joins(:booking).where(bookings: { client_id: current_client.id })
    render json: { invoices: invoices.map { |i| invoice_json(i) } }
  end

  def show
    render json: { invoice: invoice_json(@invoice) }
  end

  def download
    render json: { error: 'PDF generation not yet implemented' }, status: :not_implemented
  end

  private

  def set_invoice
    @invoice = Invoice.joins(:booking).where(bookings: { client_id: current_client.id }).find(params[:id])
  end

  def invoice_json(invoice)
    {
      id: invoice.id,
      status: invoice.respond_to?(:status) ? invoice.status : nil,
      balance: invoice.respond_to?(:balance) ? invoice.balance&.format : nil,
      created_at: invoice.created_at
    }
  end
end
