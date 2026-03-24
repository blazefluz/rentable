class Api::V1::Portal::AuthController < Api::V1::Portal::ApplicationController
  skip_before_action :authenticate_portal_user!, only: [:login, :request_password_reset, :reset_password, :confirm]

  # POST /api/v1/portal/auth/login
  def login
    company = resolve_company_from_request
    return render json: { error: 'Company not found' }, status: :not_found unless company

    client_user = ClientUser.joins(client: :company)
                            .where(email: params[:email], clients: { company_id: company.id })
                            .first

    if client_user&.authenticate(params[:password])
      unless client_user.confirmed?
        return render json: { error: 'Please confirm your email before logging in' }, status: :forbidden
      end
      unless client_user.active?
        return render json: { error: 'Account is inactive' }, status: :forbidden
      end
      client_user.update(last_sign_in_at: Time.current, sign_in_count: (client_user.sign_in_count || 0) + 1)
      render json: { token: client_user.generate_jwt, client_user: portal_user_json(client_user) }
    else
      render json: { error: 'Invalid email or password' }, status: :unauthorized
    end
  end

  # POST /api/v1/portal/auth/request_password_reset
  def request_password_reset
    company = resolve_company_from_request
    return render json: { message: 'If that email exists, a reset link has been sent' } unless company

    client_user = ClientUser.joins(client: :company)
                            .where(email: params[:email], clients: { company_id: company.id })
                            .first

    if client_user
      client_user.generate_password_reset_token!
      ClientUserMailer.password_reset_email(client_user).deliver_later
    end

    render json: { message: 'If that email exists, a reset link has been sent' }
  end

  # POST /api/v1/portal/auth/reset_password
  def reset_password
    client_user = ClientUser.find_by(password_reset_token: params[:token])

    if client_user&.password_reset_valid?
      client_user.update!(password: params[:password], password_reset_token: nil, password_reset_sent_at: nil)
      render json: { message: 'Password updated successfully' }
    else
      render json: { error: 'Invalid or expired reset token' }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/portal/auth/confirm
  def confirm
    client_user = ClientUser.find_by(confirmation_token: params[:token])

    if client_user
      client_user.update!(confirmed_at: Time.current, confirmation_token: nil)
      render json: { message: 'Account confirmed', token: client_user.generate_jwt }
    else
      render json: { error: 'Invalid confirmation token' }, status: :unprocessable_entity
    end
  end

  # GET /api/v1/portal/auth/me
  def me
    render json: { client_user: portal_user_json(current_portal_user), client: portal_client_json(current_client) }
  end

  private

  def resolve_company_from_request
    subdomain = request.headers['X-Company-Subdomain'] || request.subdomain
    Company.find_by(subdomain: subdomain) if subdomain.present?
  end

  def portal_user_json(cu)
    {
      id: cu.id,
      email: cu.email,
      full_name: cu.full_name,
      confirmed_at: cu.confirmed_at,
      last_sign_in_at: cu.last_sign_in_at
    }
  end

  def portal_client_json(client)
    {
      id: client.id,
      name: client.name,
      email: client.email,
      phone: client.phone
    }
  end
end
