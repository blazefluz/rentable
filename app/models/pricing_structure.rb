class PricingStructure < ApplicationRecord
  include ActsAsTenant
  acts_as_tenant(:company)

  belongs_to :company
  has_many :pricing_tiers, -> { order(:position) }, dependent: :destroy
  has_many :products, dependent: :nullify

  validates :name, presence: true
  validates :name, uniqueness: { scope: :company_id }

  scope :active, -> { where(deleted_at: nil, active: true) }
  scope :deleted, -> { where.not(deleted_at: nil) }

  accepts_nested_attributes_for :pricing_tiers, allow_destroy: true

  # Soft delete
  def soft_delete
    update(deleted_at: Time.current, active: false)
  end

  def restore
    update(deleted_at: nil, active: true)
  end

  def deleted?
    deleted_at.present?
  end

  # Find the applicable tier for a given duration
  def tier_for_duration(days, unit: :day)
    # Convert duration to the comparison unit (days)
    normalized_days = case unit.to_sym
    when :hour
      (days / 24.0).ceil
    when :day
      days
    when :week
      days * 7
    when :month
      days * 30
    else
      days
    end

    pricing_tiers.find do |tier|
      tier.matches_duration?(normalized_days)
    end
  end

  # Calculate price for a given duration
  def calculate_price(base_daily_price_cents, days, currency: 'USD')
    tier = tier_for_duration(days)
    return nil unless tier

    tier.calculate_price(base_daily_price_cents, days, currency: currency)
  end
end
