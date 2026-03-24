class Api::V1::StaffRolesController < ApplicationController
  before_action :set_staff_role, only: [:show, :update, :destroy]

  def index
    @staff_roles = StaffRole.active.includes(:booking, :staff_applications, :staff_assignments)

    @staff_roles = @staff_roles.where(booking_id: params[:booking_id]) if params[:booking_id].present?
    @staff_roles = @staff_roles.where(status: params[:status]) if params[:status].present?

    render json: @staff_roles.map { |role| staff_role_json(role) }
  end

  def show
    render json: staff_role_json(@staff_role, detailed: true)
  end

  def create
    @staff_role = StaffRole.new(staff_role_params)

    if @staff_role.save
      render json: staff_role_json(@staff_role), status: :created
    else
      render json: { errors: @staff_role.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @staff_role.update(staff_role_params)
      render json: staff_role_json(@staff_role)
    else
      render json: { errors: @staff_role.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @staff_role.update(deleted: true)
    render json: { message: 'Staff role deleted successfully' }
  end

  private

  def set_staff_role
    @staff_role = StaffRole.active.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Staff role not found' }, status: :not_found
  end

  def staff_role_params
    params.require(:staff_role).permit(
      :name, :description, :required_count, :booking_id, :status
    )
  end

  def staff_role_json(role, detailed: false)
    json = {
      id: role.id,
      name: role.name,
      description: role.description,
      booking_id: role.booking_id,
      required_count: role.required_count,
      filled_count: role.filled_count,
      vacancy_count: role.vacancy_count,
      has_vacancies: role.has_vacancies?,
      status: role.status,
      deleted: role.deleted,
      created_at: role.created_at,
      updated_at: role.updated_at
    }

    if detailed
      json[:applications_count] = role.staff_applications.active.count
      json[:assignments] = role.staff_assignments.active.map do |assignment|
        {
          id: assignment.id,
          user_id: assignment.user_id,
          status: assignment.status,
          start_date: assignment.start_date,
          end_date: assignment.end_date
        }
      end
    end

    json
  end
end
