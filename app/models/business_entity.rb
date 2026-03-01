class BusinessEntity < ApplicationRecord
  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  belongs_to :client
  has_many :addresses, as: :addressable, dependent: :destroy

  scope :active, -> { where(active: true, deleted: [false, nil]) }

  validates :name, presence: true

  after_initialize :set_defaults

  private

  def set_defaults
    self.active ||= true
    self.deleted ||= false
  end
end
