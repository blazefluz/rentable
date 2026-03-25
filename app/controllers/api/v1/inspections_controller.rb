class Api::V1::InspectionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_current_tenant
  before_action :set_booking
  before_action :set_inspection, only: [:show]

  # GET /api/v1/bookings/:booking_id/inspections
  def index
    inspections = @booking.inspections.active.order(created_at: :asc)
    render json: { inspections: inspections.map { |i| inspection_json(i) } }
  end

  # GET /api/v1/bookings/:booking_id/inspections/:id
  def show
    render json: { inspection: inspection_detail_json(@inspection) }
  end

  # POST /api/v1/bookings/:booking_id/inspections
  #
  # Creates an inspection and immediately completes it.
  # Required params:
  #   inspection_type       — "checkout" or "checkin"
  #   overall_condition     — "excellent", "good", "fair", "poor", "damaged"
  #   notes                 — (optional) general notes
  #   signed_by_name        — customer name
  #   customer_signature    — base64 image or token
  #   items[]               — array of per-line-item condition records:
  #     booking_line_item_id, condition, damage_found, notes, product_instance_id (optional)
  #
  def create
    type = params[:inspection_type].to_s
    return render_error("inspection_type must be 'checkout' or 'checkin'", :unprocessable_entity) unless %w[checkout checkin].include?(type)

    # Prevent duplicate inspections
    if type == 'checkout' && @booking.checkout_inspection&.completed?
      return render_error("Checkout inspection already completed for this booking", :unprocessable_entity)
    end
    if type == 'checkin' && @booking.checkin_inspection&.completed?
      return render_error("Checkin inspection already completed for this booking", :unprocessable_entity)
    end

    inspection = @booking.inspections.build(
      company:            ActsAsTenant.current_tenant,
      inspection_type:    type,
      overall_condition:  params[:overall_condition],
      notes:              params[:notes],
      signed_by_name:     params[:signed_by_name],
      customer_signature: params[:customer_signature],
      signed_at:          params[:signed_by_name].present? ? Time.current : nil
    )

    # Build per-item records using exception-based reporting.
    # Only items explicitly submitted are stored with their reported condition.
    # All remaining line items are auto-filled with a default condition after save,
    # so the record is always complete regardless of booking size.
    submitted_line_item_ids = []
    if params[:items].present?
      params[:items].each do |item_params|
        inspection.inspection_items.build(
          booking_line_item_id: item_params[:booking_line_item_id],
          product_instance_id:  item_params[:product_instance_id],
          condition:            item_params[:condition] || 'good',
          damage_found:         item_params[:damage_found] || false,
          notes:                item_params[:notes]
        )
        submitted_line_item_ids << item_params[:booking_line_item_id].to_s
      end
    end

    ActiveRecord::Base.transaction do
      inspection.save!

      # Auto-fill items not explicitly submitted — default to 'good' / no damage
      remaining = @booking.booking_line_items.active
                          .where.not(id: submitted_line_item_ids)
      remaining.find_each do |line_item|
        inspection.inspection_items.create!(
          booking_line_item_id: line_item.id,
          condition:            'good',
          damage_found:         false
        )
      end

      # Attach photos to the inspection itself (overall)
      if params[:photos].present?
        inspection.photos.attach(params[:photos])
      end

      # Attach photos to individual items
      if params[:item_photos].present?
        params[:item_photos].each do |item_photo|
          item = inspection.inspection_items.find_by(booking_line_item_id: item_photo[:booking_line_item_id])
          item&.photos&.attach(item_photo[:files])
        end
      end

      # Complete the inspection — triggers workflow side effects
      success = if type == 'checkout'
        inspection.complete_checkout!(user: current_user)
      else
        inspection.complete_checkin!(user: current_user)
      end

      raise ActiveRecord::Rollback unless success
    end

    if inspection.completed?
      render json: { inspection: inspection_detail_json(inspection) }, status: :created
    else
      render_error("Inspection could not be completed", :unprocessable_entity)
    end
  rescue ActiveRecord::RecordInvalid => e
    render_error(e.message, :unprocessable_entity)
  end

  private

  def set_booking
    @booking = Booking.not_deleted.find(params[:booking_id])
  rescue ActiveRecord::RecordNotFound
    render_error("Booking not found", :not_found)
  end

  def set_inspection
    @inspection = @booking.inspections.active.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render_error("Inspection not found", :not_found)
  end

  def inspection_json(inspection)
    {
      id:               inspection.id,
      inspection_type:  inspection.inspection_type,
      overall_condition: inspection.overall_condition,
      damage_found:     inspection.damage_found,
      signed_by_name:   inspection.signed_by_name,
      signed_at:        inspection.signed_at,
      completed_at:     inspection.completed_at,
      conducted_by:     inspection.conducted_by&.slice(:id, :name, :email),
      item_count:       inspection.inspection_items.size,
      damaged_items:    inspection.inspection_items.count(&:damage_found?),
      created_at:       inspection.created_at
    }
  end

  def inspection_detail_json(inspection)
    inspection_json(inspection).merge(
      notes:    inspection.notes,
      items:    inspection.inspection_items.map { |i| inspection_item_json(i) },
      condition_delta: inspection.condition_delta,
      photos:   inspection.photos.map { |p| url_for(p) }
    )
  end

  def inspection_item_json(item)
    {
      id:                    item.id,
      booking_line_item_id:  item.booking_line_item_id,
      product_instance_id:   item.product_instance_id,
      product_name:          item.booking_line_item.bookable&.name,
      condition:             item.condition,
      damage_found:          item.damage_found,
      notes:                 item.notes,
      photos:                item.photos.map { |p| url_for(p) }
    }
  end

  def render_error(message, status)
    render json: { error: message }, status: status
  end
end
