class Api::V1::Portal::ProfileController < Api::V1::Portal::ApplicationController
  def show
    render json: {
      client_user: {
        id: current_portal_user.id,
        email: current_portal_user.email,
        full_name: current_portal_user.full_name,
        confirmed_at: current_portal_user.confirmed_at,
        last_sign_in_at: current_portal_user.last_sign_in_at
      },
      client: {
        id: current_client.id,
        name: current_client.name,
        email: current_client.email,
        phone: current_client.phone
      }
    }
  end

  def update
    if current_portal_user.update(portal_user_params)
      render json: { message: 'Profile updated' }
    else
      render json: { errors: current_portal_user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def portal_user_params
    params.require(:portal_user).permit(:email, :password, :full_name)
  end
end
