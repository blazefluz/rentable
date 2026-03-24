class PackingList < ApplicationRecord
  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Tenant association
  belongs_to :company
  belongs_to :booking

  # Enums
  enum :status, {
    draft: 0,
    pending_packing: 1,
    partially_packed: 2,
    fully_packed: 3,
    verified: 4,
    shipped: 5
  }, prefix: true

  # Validations
  validates :packing_list_number, presence: true, uniqueness: true
  validates :issue_date, presence: true
  validates :status, presence: true

  # Scopes
  scope :active, -> { where(deleted: false) }
  scope :pending, -> { where(status: [:draft, :pending_packing, :partially_packed]) }
  scope :ready_to_ship, -> { where(status: [:fully_packed, :verified]) }

  # Callbacks
  before_validation :generate_packing_list_number, on: :create
  before_validation :set_issue_date, on: :create

  # Instance methods
  def mark_as_packed!(packed_by_user)
    update!(
      status: :fully_packed,
      packed_by: packed_by_user
    )
  end

  def mark_as_verified!(verified_by_user)
    update!(
      status: :verified,
      verified_by: verified_by_user
    )
  end

  def mark_as_shipped!
    update!(status: :shipped)
  end

  def soft_delete!
    update!(deleted: true)
  end

  def generate_pdf
    # TODO: Implement PackingListPdfGenerator
    # PackingListPdfGenerator.new(self).generate
  end

  private

  def generate_packing_list_number
    return if packing_list_number.present?

    sequence = DocumentNumberSequence.find_or_create_for_company(
      company: company,
      sequence_type: :packing_list
    )

    self.packing_list_number = sequence.next_number
  end

  def set_issue_date
    self.issue_date ||= Date.today
  end
end
