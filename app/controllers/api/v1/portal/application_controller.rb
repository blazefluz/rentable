class Api::V1::Portal::ApplicationController < ActionController::API
  include PortalAuthenticatable

  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ActiveRecord::RecordInvalid, with: :unprocessable

  private

  def not_found
    render json: { error: 'Not found' }, status: :not_found
  end

  def unprocessable(e)
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  def pagination_meta(collection)
    {
      current_page: collection.respond_to?(:current_page) ? collection.current_page : 1,
      total_count: collection.respond_to?(:total_count) ? collection.total_count : collection.size
    }
  end
end
