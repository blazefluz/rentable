class Api::V1::CashFlowForecastsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_current_tenant

  # GET /api/v1/cash_flow_forecast?horizon=30
  # Returns projected cash inflows and outflows for the next 30, 60, or 90 days.
  #
  # Query params:
  #   horizon (integer) - forecast window in days: 30 (default), 60, or 90
  #
  def show
    horizon = params[:horizon].to_i
    horizon = 30 unless [30, 60, 90].include?(horizon)

    forecast = Financial::CashFlowForecast.new(
      company: ActsAsTenant.current_tenant,
      horizon_days: horizon
    ).forecast

    render json: { forecast: forecast }
  end
end
