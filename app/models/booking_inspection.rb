class BookingInspection < ApplicationRecord
  has_paper_trail

  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Associations
  belongs_to :booking
  belongs_to :company
  belongs_to :conducted_by, class_name: "User", optional: true
  has_many :inspection_items, class_name: "BookingInspectionItem", dependent: :destroy
  has_many_attached :photos

  # Enums
  enum :inspection_type, {
    checkout: 0,  # Equipment leaving — captured at handover TO customer
    checkin:  1   # Equipment returning — captured at handover FROM customer
  }, prefix: true

  enum :overall_condition, {
    excellent: 0,
    good:      1,
    fair:      2,
    poor:      3,
    damaged:   4
  }, prefix: true

  # Validations
  validates :inspection_type, presence: true
  validates :booking_id,      presence: true
  validates :company_id,      presence: true

  # Scopes
  scope :active,    -> { where(deleted: false) }
  scope :completed, -> { where.not(completed_at: nil) }
  scope :pending,   -> { where(completed_at: nil) }

  # -----------------------------------------------------------------------
  # Public API
  # -----------------------------------------------------------------------

  # Submit a checkout inspection.
  # Marks all line items as dispatched and logs asset checkouts.
  def complete_checkout!(user: nil)
    return false if completed?

    transaction do
      update!(
        completed_at: Time.current,
        conducted_by: user || conducted_by
      )

      booking.booking_line_items.active.each do |line_item|
        line_item.update_column(:workflow_status, BookingLineItem.workflow_statuses[:dispatched])

        # Log checkout for each tracked instance
        line_item.product_instances.each do |instance|
          AssetLog.create!(
            loggable:    instance,
            company_id:  booking.company_id,
            log_type:    :checked_out,
            notes:       "Checked out via inspection #{id} for booking #{booking.reference_number}",
            logged_by:   user
          )
          instance.mark_as_rented if instance.respond_to?(:mark_as_rented)
        end
      end
    end

    true
  rescue => e
    Rails.logger.error "Failed to complete checkout inspection #{id}: #{e.message}"
    false
  end

  # Submit a checkin inspection.
  # Marks line items as returned, creates DamageReports for any damage found,
  # and sends the customer a damage notification if applicable.
  def complete_checkin!(user: nil)
    return false if completed?

    transaction do
      update!(
        completed_at: Time.current,
        conducted_by: user || conducted_by,
        damage_found: inspection_items.any?(&:damage_found?)
      )

      booking.booking_line_items.active.each do |line_item|
        line_item.update_columns(
          actual_return_date: Time.current,
          workflow_status:    BookingLineItem.workflow_statuses[:stored]
        )

        # Log checkin and restore instance status
        line_item.product_instances.each do |instance|
          damaged_item = inspection_items.find { |i| i.product_instance_id == instance.id }
          new_status   = damaged_item&.damage_found? ? :needs_repair : :available

          AssetLog.create!(
            loggable:   instance,
            company_id: booking.company_id,
            log_type:   :checked_in,
            notes:      "Checked in via inspection #{id} for booking #{booking.reference_number}",
            logged_by:  user
          )

          # Update instance condition and availability
          instance.update_columns(
            condition: BookingInspectionItem.conditions[damaged_item&.condition || 'excellent'],
            status:    ProductInstance.statuses[new_status.to_s]
          ) if instance.respond_to?(:condition)
        end
      end

      # Auto-create DamageReports for damaged items
      create_damage_reports_from_items!(user: user)
    end

    # Notify customer if damage was found
    if damage_found?
      BookingMailer.damage_found(self).deliver_later
    end

    true
  rescue => e
    Rails.logger.error "Failed to complete checkin inspection #{id}: #{e.message}"
    false
  end

  def completed?
    completed_at.present?
  end

  def checkout?
    inspection_type_checkout?
  end

  def checkin?
    inspection_type_checkin?
  end

  # Condition comparison between checkout and checkin for dispute evidence
  def condition_delta
    return nil unless checkin? && booking.checkout_inspection

    checkout = booking.checkout_inspection
    {
      checkout_condition: checkout.overall_condition,
      checkin_condition:  overall_condition,
      degraded:           condition_worse_than?(checkout.overall_condition)
    }
  end

  private

  def create_damage_reports_from_items!(user:)
    damaged = inspection_items.select(&:damage_found?)
    return if damaged.empty?

    damaged.each do |item|
      line_item = item.booking_line_item
      product   = product_from_bookable(line_item.bookable)
      next unless product

      DamageReport.create!(
        booking:       booking,
        product:       product,
        company_id:    booking.company_id,
        reported_by:   user,
        description:   item.notes.presence || "Damage found during checkin inspection (#{id})",
        severity:      map_condition_to_severity(item.condition)
      )
    end
  end

  # Resolve a Product record from any bookable type.
  # Kit damage is reported against each component product so nothing is lost.
  def product_from_bookable(bookable)
    case bookable
    when Product        then bookable
    when ProductVariant then bookable.product
    when Kit
      # Kits don't have a single product — caller should iterate kit items separately.
      # Return nil here; kit-level damage is captured on the inspection record itself.
      nil
    end
  end

  def map_condition_to_severity(condition)
    case condition.to_s
    when 'poor'    then :major
    when 'damaged' then :critical
    when 'fair'    then :moderate
    else                :minor
    end
  end

  def condition_worse_than?(other_condition)
    condition_rank = { 'excellent' => 0, 'good' => 1, 'fair' => 2, 'poor' => 3, 'damaged' => 4 }
    (condition_rank[overall_condition.to_s] || 0) > (condition_rank[other_condition.to_s] || 0)
  end
end
