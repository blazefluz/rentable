class Api::V1::StaffApplicationsController < ApplicationController
  before_action :set_staff_application, only: [:show, :update, :destroy, :approve, :reject]

  def index
    @applications = StaffApplication.active
                                    .joins(:staff_role)
                                    .where(staff_roles: { company_id: ActsAsTenant.current_tenant.id })
                                    .includes(:staff_role, :user, :reviewer)

    @applications = @applications.where(staff_role_id: params[:staff_role_id]) if params[:staff_role_id].present?
    @applications = @applications.where(user_id: params[:user_id]) if params[:user_id].present?
    @applications = @applications.where(status: params[:status]) if params[:status].present?

    render json: @applications.map { |application| staff_application_json(application) }
  end

  def show
    render json: staff_application_json(@application)
  end

  def create
    @application = StaffApplication.new(staff_application_params)
    @application.applied_at = Time.current

    if @application.save
      render json: staff_application_json(@application), status: :created
    else
      render json: { errors: @application.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @application.update(staff_application_params)
      render json: staff_application_json(@application)
    else
      render json: { errors: @application.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @application.update(deleted: true)
    render json: { message: 'Staff application deleted successfully' }
  end

  def approve
    @application.approve!(reviewer: current_user)
    render json: staff_application_json(@application)
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  def reject
    @application.reject!(reviewer: current_user, reason: params[:reason])
    render json: staff_application_json(@application)
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  private

  def set_staff_application
    @application = StaffApplication.active
                                   .joins(:staff_role)
                                   .where(staff_roles: { company_id: ActsAsTenant.current_tenant.id })
                                   .find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Staff application not found' }, status: :not_found
  end

  def staff_application_params
    params.require(:staff_application).permit(
      :staff_role_id, :user_id, :notes
    )
  end

  def staff_application_json(application)
    {
      id: application.id,
      staff_role_id: application.staff_role_id,
      user_id: application.user_id,
      status: application.status,
      notes: application.notes,
      applied_at: application.applied_at,
      reviewed_at: application.reviewed_at,
      reviewer_id: application.reviewer_id,
      deleted: application.deleted,
      created_at: application.created_at,
      updated_at: application.updated_at
    }
  end
end
