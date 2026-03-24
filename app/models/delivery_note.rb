class DeliveryNote < ApplicationRecord
  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Tenant association
  belongs_to :company
  belongs_to :booking

  # Enums
  enum :status, {
    draft: 0,
    scheduled: 1,
    in_transit: 2,
    delivered: 3,
    failed: 4,
    returned: 5
  }, prefix: true

  # Validations
  validates :delivery_note_number, presence: true, uniqueness: true
  validates :issue_date, presence: true
  validates :status, presence: true

  # Scopes
  scope :active, -> { where(deleted: false) }
  scope :pending, -> { where(status: [:draft, :scheduled, :in_transit]) }
  scope :completed, -> { where(status: [:delivered]) }
  scope :failed_deliveries, -> { where(status: [:failed, :returned]) }

  # Callbacks
  before_validation :generate_delivery_note_number, on: :create
  before_validation :set_issue_date, on: :create

  # Instance methods
  def schedule_delivery!(delivery_datetime)
    update!(
      status: :scheduled,
      delivery_date: delivery_datetime
    )
  end

  def mark_in_transit!(delivered_by_user)
    update!(
      status: :in_transit,
      delivered_by: delivered_by_user
    )
  end

  def mark_as_delivered!(received_by_user, signature_data = nil)
    update!(
      status: :delivered,
      received_by: received_by_user,
      signature: signature_data,
      delivery_date: Time.current
    )
  end

  def mark_as_failed!(reason)
    update!(
      status: :failed,
      notes: [notes, "Failed: #{reason}"].compact.join("\n")
    )
  end

  def mark_as_returned!(reason = nil)
    update!(
      status: :returned,
      notes: [notes, "Returned: #{reason}"].compact.join("\n")
    )
  end

  def soft_delete!
    update!(deleted: true)
  end

  def generate_pdf
    # TODO: Implement DeliveryNotePdfGenerator
    # DeliveryNotePdfGenerator.new(self).generate
  end

  private

  def generate_delivery_note_number
    return if delivery_note_number.present?

    sequence = DocumentNumberSequence.find_or_create_for_company(
      company: company,
      sequence_type: :delivery_note
    )

    self.delivery_note_number = sequence.next_number
  end

  def set_issue_date
    self.issue_date ||= Date.today
  end
end
