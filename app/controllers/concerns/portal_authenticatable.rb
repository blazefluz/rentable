module PortalAuthenticatable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_portal_user!
  end

  private

  def authenticate_portal_user!
    token = extract_portal_token
    return render_portal_unauthorized unless token

    @current_portal_user = ClientUser.from_jwt(token)
    return render_portal_unauthorized unless @current_portal_user&.active?

    @current_client = @current_portal_user.client
    ActsAsTenant.current_tenant = @current_client.company
    @current_company = @current_client.company
  end

  def current_portal_user
    @current_portal_user
  end

  def current_client
    @current_client
  end

  def extract_portal_token
    auth_header = request.headers['Authorization']
    return nil unless auth_header&.start_with?('Bearer ')
    auth_header.split(' ').last
  end

  def render_portal_unauthorized
    render json: { error: 'Unauthorized' }, status: :unauthorized
  end
end
