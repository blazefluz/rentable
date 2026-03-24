class Receipt < ApplicationRecord
  # Money gem integration
  monetize :amount_cents

  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Tenant association
  belongs_to :company
  belongs_to :booking
  belongs_to :payment

  # Validations
  validates :receipt_number, presence: true, uniqueness: true
  validates :issue_date, presence: true
  validates :amount_cents, numericality: { greater_than_or_equal_to: 0 }

  # Scopes
  scope :active, -> { where(deleted: false) }

  # Callbacks
  before_validation :generate_receipt_number, on: :create
  before_validation :set_issue_date, on: :create
  before_validation :set_amount_from_payment, on: :create

  # Instance methods
  def soft_delete!
    update!(deleted: true)
  end

  def generate_pdf
    # TODO: Implement ReceiptPdfGenerator
    # ReceiptPdfGenerator.new(self).generate
  end

  private

  def generate_receipt_number
    return if receipt_number.present?

    sequence = DocumentNumberSequence.find_or_create_for_company(
      company: company,
      sequence_type: :receipt
    )

    self.receipt_number = sequence.next_number
  end

  def set_issue_date
    self.issue_date ||= Date.today
  end

  def set_amount_from_payment
    if payment && amount_cents.zero?
      self.amount_cents = payment.amount_cents
      self.amount_currency = payment.amount_currency
      self.payment_method = payment.payment_method
    end
  end
end
