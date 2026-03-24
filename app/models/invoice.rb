class Invoice < ApplicationRecord
  # Money gem integration
  monetize :subtotal_cents, :tax_cents, :total_cents, :paid_cents, :balance_cents

  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Tenant association
  belongs_to :company
  belongs_to :booking

  # Enums
  enum :status, {
    draft: 0,
    sent: 1,
    viewed: 2,
    partially_paid: 3,
    paid: 4,
    overdue: 5,
    cancelled: 6,
    refunded: 7
  }, prefix: true

  # Validations
  validates :invoice_number, presence: true, uniqueness: true
  validates :issue_date, presence: true
  validates :status, presence: true
  validates :subtotal_cents, :tax_cents, :total_cents, :paid_cents, :balance_cents,
            numericality: { greater_than_or_equal_to: 0 }

  # Scopes
  scope :active, -> { where(deleted: false) }
  scope :unpaid, -> { where(status: [:draft, :sent, :viewed, :partially_paid, :overdue]) }
  scope :overdue_invoices, -> { where('due_date < ?', Date.today).where(status: [:sent, :viewed, :partially_paid]) }

  # Callbacks
  before_validation :generate_invoice_number, on: :create
  before_validation :set_issue_date, on: :create
  before_validation :calculate_totals
  after_update :check_overdue_status

  # Instance methods
  def overdue?
    due_date.present? && due_date < Date.today && ![:paid, :cancelled, :refunded].include?(status.to_sym)
  end

  def mark_as_paid!(payment_amount_cents = nil)
    amount = payment_amount_cents || total_cents

    self.paid_cents += amount
    self.balance_cents = total_cents - paid_cents

    if balance_cents <= 0
      self.status = :paid
      self.balance_cents = 0
    else
      self.status = :partially_paid
    end

    save!
  end

  def mark_as_sent!
    update!(status: :sent) if status_draft?
  end

  def mark_as_viewed!
    update!(status: :viewed) if [:draft, :sent].include?(status.to_sym)
  end

  def cancel!
    update!(status: :cancelled)
  end

  def refund!(refund_amount_cents = nil)
    amount = refund_amount_cents || paid_cents

    self.paid_cents -= amount
    self.balance_cents = total_cents - paid_cents
    self.status = :refunded

    save!
  end

  def soft_delete!
    update!(deleted: true)
  end

  def generate_pdf
    # TODO: Implement InvoicePdfGenerator
    # InvoicePdfGenerator.new(self).generate
  end

  private

  def generate_invoice_number
    return if invoice_number.present?

    sequence = DocumentNumberSequence.find_or_create_for_company(
      company: company,
      sequence_type: :invoice
    )

    self.invoice_number = sequence.next_number
  end

  def set_issue_date
    self.issue_date ||= Date.today
  end

  def calculate_totals
    if booking
      # Get subtotal from booking
      self.subtotal_cents = booking.subtotal_cents || booking.total_price_cents
      self.subtotal_currency = booking.subtotal_currency || booking.total_price_currency

      # Get tax from booking
      self.tax_cents = booking.tax_total_cents || 0
      self.tax_currency = booking.tax_total_currency || subtotal_currency

      # Calculate total
      self.total_cents = subtotal_cents + tax_cents
      self.total_currency = subtotal_currency

      # Calculate balance (total - paid)
      self.balance_cents = total_cents - paid_cents
      self.balance_currency = total_currency
    end
  end

  def check_overdue_status
    if overdue? && !status_overdue?
      update_column(:status, Invoice.statuses[:overdue])
    end
  end
end
