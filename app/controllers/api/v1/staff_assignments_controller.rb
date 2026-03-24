class Api::V1::StaffAssignmentsController < ApplicationController
  before_action :set_staff_assignment, only: [:show, :update, :destroy, :confirm, :start, :complete, :cancel]

  def index
    @assignments = StaffAssignment.active
                                  .joins(:staff_role)
                                  .where(staff_roles: { company_id: ActsAsTenant.current_tenant.id })
                                  .includes(:staff_role, :user, :booking)

    @assignments = @assignments.where(booking_id: params[:booking_id]) if params[:booking_id].present?
    @assignments = @assignments.where(user_id: params[:user_id]) if params[:user_id].present?
    @assignments = @assignments.where(staff_role_id: params[:staff_role_id]) if params[:staff_role_id].present?
    @assignments = @assignments.where(status: params[:status]) if params[:status].present?

    render json: @assignments.map { |assignment| staff_assignment_json(assignment) }
  end

  def show
    render json: staff_assignment_json(@assignment)
  end

  def create
    @assignment = StaffAssignment.new(staff_assignment_params)

    if @assignment.save
      render json: staff_assignment_json(@assignment), status: :created
    else
      render json: { errors: @assignment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @assignment.update(staff_assignment_update_params)
      render json: staff_assignment_json(@assignment)
    else
      render json: { errors: @assignment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @assignment.update(deleted: true)
    render json: { message: 'Staff assignment deleted successfully' }
  end

  def confirm
    @assignment.confirm!
    render json: staff_assignment_json(@assignment)
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  def start
    @assignment.start!
    render json: staff_assignment_json(@assignment)
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  def complete
    @assignment.complete!
    render json: staff_assignment_json(@assignment)
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  def cancel
    @assignment.cancel!
    render json: staff_assignment_json(@assignment)
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  private

  def set_staff_assignment
    @assignment = StaffAssignment.active
                                 .joins(:staff_role)
                                 .where(staff_roles: { company_id: ActsAsTenant.current_tenant.id })
                                 .find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Staff assignment not found' }, status: :not_found
  end

  def staff_assignment_params
    params.require(:staff_assignment).permit(
      :staff_role_id, :booking_id, :user_id, :start_date, :end_date, :notes
    )
  end

  def staff_assignment_update_params
    params.require(:staff_assignment).permit(
      :start_date, :end_date, :notes, :status
    )
  end

  def staff_assignment_json(assignment)
    {
      id: assignment.id,
      staff_role_id: assignment.staff_role_id,
      booking_id: assignment.booking_id,
      user_id: assignment.user_id,
      status: assignment.status,
      start_date: assignment.start_date,
      end_date: assignment.end_date,
      notes: assignment.notes,
      deleted: assignment.deleted,
      created_at: assignment.created_at,
      updated_at: assignment.updated_at
    }
  end
end
