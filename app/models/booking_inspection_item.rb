class BookingInspectionItem < ApplicationRecord
  # Associations
  belongs_to :booking_inspection
  belongs_to :booking_line_item
  belongs_to :product_instance, optional: true
  has_many_attached :photos

  # Condition mirrors ProductInstance.condition so we can update the instance directly
  enum :condition, {
    excellent: 0,
    good:      1,
    fair:      2,
    poor:      3,
    damaged:   4
  }, prefix: true

  # Validations
  validates :booking_inspection_id, presence: true
  validates :booking_line_item_id,  presence: true

  # Scopes
  scope :damaged, -> { where(damage_found: true) }

  def damage_found?
    damage_found
  end
end
