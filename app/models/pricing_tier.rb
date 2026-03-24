class PricingTier < ApplicationRecord
  belongs_to :pricing_structure

  monetize :price_per_unit_cents, allow_nil: true, as: :price_per_unit_amount

  enum :duration_unit, {
    hour: 0,
    day: 1,
    week: 2,
    month: 3
  }

  validates :min_duration, presence: true, numericality: { greater_than: 0, allow_nil: false }
  validates :duration_unit, presence: true
  validates :position, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :has_price_or_multiplier
  validate :max_duration_greater_than_min

  scope :ordered, -> { order(:position) }

  # Check if this tier applies to a given duration (in days)
  def matches_duration?(days)
    return false if days < min_duration
    return true if max_duration.nil?
    days <= max_duration
  end

  # Calculate price for this tier
  # If price_per_unit_cents is set, use it directly
  # If price_multiplier is set, apply it to base_daily_price_cents
  def calculate_price(base_daily_price_cents, days, currency: 'USD')
    units = calculate_units(days)

    if price_per_unit_cents.present?
      # Use explicit price
      Money.new(price_per_unit_cents * units, currency)
    elsif price_multiplier.present?
      # Apply multiplier to base price
      price_per_day = (base_daily_price_cents * price_multiplier).round
      Money.new(price_per_day * units, currency)
    else
      # Fallback to base price
      Money.new(base_daily_price_cents * days, currency)
    end
  end

  private

  def has_price_or_multiplier
    if price_per_unit_cents.blank? && price_multiplier.blank?
      errors.add(:base, 'Must specify either price_per_unit_cents or price_multiplier')
    end
  end

  def max_duration_greater_than_min
    return if max_duration.nil? || min_duration.nil?
    if max_duration < min_duration
      errors.add(:max_duration, 'must be greater than or equal to min_duration')
    end
  end

  def calculate_units(days)
    case duration_unit.to_sym
    when :hour
      days * 24
    when :day
      days
    when :week
      (days / 7.0).ceil
    when :month
      (days / 30.0).ceil
    else
      days
    end
  end
end
