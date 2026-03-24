class Quote < ApplicationRecord
  # Money gem integration
  monetize :subtotal_cents, :tax_cents, :total_cents

  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Tenant association
  belongs_to :company

  # Associations
  belongs_to :booking

  # Enums
  enum :status, {
    draft: 0,
    sent: 1,
    viewed: 2,
    accepted: 3,
    declined: 4,
    expired: 5,
    converted: 6
  }, prefix: true

  # Validations
  validates :quote_number, presence: true, uniqueness: true
  validates :status, presence: true
  validates :subtotal_cents, :tax_cents, :total_cents, numericality: { greater_than_or_equal_to: 0 }
  validates :valid_until, presence: true
  validate :valid_until_in_future, on: :create

  # Scopes
  scope :active, -> { where(deleted: false) }
  scope :pending, -> { where(status: [:draft, :sent, :viewed]) }
  scope :expired_quotes, -> { where('valid_until < ?', Date.today).where.not(status: [:accepted, :declined, :converted]) }
  scope :by_status, ->(status) { where(status: status) if status.present? }

  # Callbacks
  before_validation :generate_quote_number, on: :create
  before_validation :calculate_totals
  after_update :check_expiry

  # Instance methods
  def expired?
    valid_until < Date.today && ![:accepted, :declined, :converted].include?(status.to_sym)
  end

  def accept!(user: nil)
    return false if expired?

    update!(
      status: :accepted,
      accepted_at: Time.current
    )
  end

  def decline!(reason: nil)
    update!(
      status: :declined,
      declined_at: Time.current,
      decline_reason: reason
    )
  end

  def convert_to_booking!
    return false unless status_accepted?

    update!(
      status: :converted,
      converted_to_booking_at: Time.current
    )
  end

  def mark_as_sent!
    update!(status: :sent) if status_draft?
  end

  def mark_as_viewed!
    update!(status: :viewed) if [:draft, :sent].include?(status.to_sym)
  end

  def soft_delete!
    update!(deleted: true)
  end

  def generate_pdf!
    QuotePdfGenerator.new(self).generate
  end

  private

  def generate_quote_number
    return if quote_number.present?

    sequence = DocumentNumberSequence.find_or_create_for_company(
      company: company,
      sequence_type: :quote
    )

    self.quote_number = sequence.next_number
  end

  def calculate_totals
    # Subtotal comes from booking line items
    if booking
      self.subtotal_cents = booking.total_price_cents
      self.subtotal_currency = booking.total_price_currency

      # Calculate tax (if applicable)
      # This is a simple example - adjust based on your tax calculation logic
      self.tax_cents = (subtotal_cents * 0.0).to_i # Default 0% - override if needed
      self.tax_currency = subtotal_currency

      # Calculate total
      self.total_cents = subtotal_cents + tax_cents
      self.total_currency = subtotal_currency
    end
  end

  def valid_until_in_future
    if valid_until.present? && valid_until < Date.today
      errors.add(:valid_until, 'must be in the future')
    end
  end

  def check_expiry
    if expired? && !status_expired?
      update_column(:status, Quote.statuses[:expired])
    end
  end
end
