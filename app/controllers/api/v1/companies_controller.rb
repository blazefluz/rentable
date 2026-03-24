class Api::V1::CompaniesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:signup, :create, :check_subdomain]
  skip_before_action :set_current_tenant, only: [:signup, :create, :check_subdomain]
  before_action :set_company, only: [:show, :update, :settings, :branding]
  before_action :authorize_company_admin, only: [:update, :settings, :branding]

  # POST /api/v1/companies/signup
  # Public endpoint for company registration
  def signup
    @company = Company.new(signup_params)

    if @company.save
      # Create admin user for the company
      admin_user = @company.users.create!(
        name: params[:admin_name],
        email: params[:admin_email],
        password: params[:admin_password],
        password_confirmation: params[:admin_password],
        role: :admin,
        email_verified_at: Time.current
      )

      # Generate token for the admin user
      token = admin_user.generate_jwt

      render json: {
        company: company_response(@company),
        user: user_response(admin_user),
        token: token,
        message: 'Company created successfully. Welcome to Rentable!'
      }, status: :created
    else
      render json: {
        errors: @company.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # Alias for signup
  def create
    signup
  end

  # GET /api/v1/companies/check_subdomain?subdomain=acme
  # Check if subdomain is available
  def check_subdomain
    subdomain = params[:subdomain].to_s.downcase.strip

    if subdomain.blank?
      return render json: { available: false, message: 'Subdomain cannot be blank' }
    end

    if Company::RESERVED_SUBDOMAINS.include?(subdomain)
      return render json: { available: false, message: 'This subdomain is reserved' }
    end

    if subdomain.length < 3 || subdomain.length > 63
      return render json: { available: false, message: 'Subdomain must be between 3 and 63 characters' }
    end

    unless subdomain.match?(/\A[a-z0-9][a-z0-9\-]*[a-z0-9]\z/)
      return render json: { available: false, message: 'Subdomain can only contain letters, numbers, and hyphens' }
    end

    available = !Company.exists?(['LOWER(subdomain) = ?', subdomain])

    render json: {
      available: available,
      message: available ? 'Subdomain is available' : 'Subdomain is already taken',
      suggested: available ? nil : generate_suggestions(subdomain)
    }
  end

  # GET /api/v1/companies/current
  def show
    render json: {
      company: company_response(@company)
    }
  end

  # PATCH /api/v1/companies/current
  def update
    if @company.update(update_params)
      render json: {
        company: company_response(@company),
        message: 'Company updated successfully'
      }
    else
      render json: {
        errors: @company.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # GET /api/v1/companies/settings
  def settings
    render json: {
      settings: format_settings(@company.settings),
      branding: @company.branding,
      subscription: {
        tier: @company.subscription_tier,
        status: @company.status,
        trial_ends_at: @company.trial_ends_at,
        trial_days_remaining: @company.trial_days_remaining,
        features: available_features
      },
      limits: {
        max_users: @company.max_users,
        current_users: @company.users.active.count,
        max_products: @company.max_products,
        current_products: @company.products.active.count,
        max_bookings_per_month: @company.max_bookings_per_month
      }
    }
  end

  # PATCH /api/v1/companies/branding
  def branding
    if @company.update_branding!(branding_params)
      render json: {
        branding: @company.branding,
        message: 'Branding updated successfully'
      }
    else
      render json: {
        errors: @company.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  private

  def set_company
    @company = current_company || current_user&.company

    unless @company
      render json: { error: 'Company not found' }, status: :not_found
    end
  end

  def authorize_company_admin
    unless current_user&.role_admin?
      render json: { error: 'Unauthorized. Admin access required.' }, status: :forbidden
    end
  end

  def signup_params
    params.permit(
      :name,
      :subdomain,
      :business_email,
      :business_phone,
      :address,
      :timezone,
      :default_currency
    )
  end

  def update_params
    params.permit(
      :name,
      :business_email,
      :business_phone,
      :address,
      :timezone,
      :default_currency,
      settings: {}
    )
  end

  def branding_params
    params.permit(
      :logo,
      :primary_color,
      :secondary_color,
      :primaryColor,
      :secondaryColor
    ).transform_keys(&:underscore)
  end

  def company_response(company)
    {
      id: company.id,
      name: company.name,
      subdomain: company.subdomain,
      custom_domain: company.custom_domain,
      business_email: company.business_email,
      business_phone: company.business_phone,
      address: company.address,
      timezone: company.timezone,
      default_currency: company.default_currency,
      status: company.status,
      subscription_tier: company.subscription_tier,
      trial_ends_at: company.trial_ends_at,
      active: company.active,
      primary_domain: company.primary_domain,
      created_at: company.created_at
    }
  end

  def user_response(user)
    {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role
    }
  end

  def available_features
    features = [
      :basic_bookings,
      :product_management,
      :client_management,
      :multi_location,
      :advanced_analytics,
      :api_access,
      :white_label,
      :custom_domain,
      :priority_support,
      :unlimited_users,
      :contracts,
      :recurring_bookings,
      :product_bundles
    ]

    features.map do |feature|
      {
        name: feature,
        enabled: @company.feature_enabled?(feature)
      }
    end
  end

  def generate_suggestions(subdomain)
    suggestions = []

    # Add numbers
    (1..3).each do |n|
      candidate = "#{subdomain}#{n}"
      suggestions << candidate unless Company.exists?(['LOWER(subdomain) = ?', candidate])
    end

    # Add common suffixes
    %w[app rental rentals co hq].each do |suffix|
      candidate = "#{subdomain}-#{suffix}"
      suggestions << candidate unless Company.exists?(['LOWER(subdomain) = ?', candidate])
    end

    suggestions.take(3)
  end

  def format_settings(settings)
    {
      payment: {
        # Security Deposit
        require_security_deposit: settings.dig('payment', 'require_security_deposit') || false,
        security_deposit_type: settings.dig('payment', 'security_deposit_type') || 'percentage',
        security_deposit_fixed_cents: settings.dig('payment', 'security_deposit_fixed_cents') || 0,
        security_deposit_percentage: settings.dig('payment', 'security_deposit_percentage') || 20.0,
        security_deposit_per_item_cents: settings.dig('payment', 'security_deposit_per_item_cents') || 0,

        # Payment Terms & Timing
        payment_terms_days: settings.dig('payment', 'payment_terms_days') || 0,
        payment_due_timing: settings.dig('payment', 'payment_due_timing') || 'upfront',
        allow_partial_payment: settings.dig('payment', 'allow_partial_payment') || false,

        # Existing
        auto_payment_enabled: settings.dig('payment', 'auto_payment_enabled') || false,
        payment_methods: settings.dig('payment', 'payment_methods') || ['credit_card', 'bank_transfer']
      },

      fees: {
        # Late Fees
        late_fee_daily_rate_cents: settings.dig('fees', 'late_fee_daily_rate_cents') || 0,
        late_fee_grace_period_hours: settings.dig('fees', 'late_fee_grace_period_hours') || 24,
        late_fee_calculation_method: settings.dig('fees', 'late_fee_calculation_method') || 'flat',

        # Damage & Cleaning
        damage_fee_type: settings.dig('fees', 'damage_fee_type') || 'percentage',
        damage_fee_fixed_cents: settings.dig('fees', 'damage_fee_fixed_cents') || 0,
        damage_fee_percentage: settings.dig('fees', 'damage_fee_percentage') || 100.0,
        cleaning_fee_cents: settings.dig('fees', 'cleaning_fee_cents') || 0,

        # Restocking
        restocking_fee_percentage: settings.dig('fees', 'restocking_fee_percentage') || 0.0
      },

      booking: {
        # Duration Constraints
        minimum_booking_hours: settings.dig('booking', 'minimum_booking_hours') || 24,
        maximum_booking_days: settings.dig('booking', 'maximum_booking_days') || 365,

        # Lead Time & Buffer
        booking_lead_time_hours: settings.dig('booking', 'booking_lead_time_hours') || 24,
        buffer_time_hours: settings.dig('booking', 'buffer_time_hours') || 2,
        allow_same_day_booking: settings.dig('booking', 'allow_same_day_booking').nil? ? false : settings.dig('booking', 'allow_same_day_booking'),

        # Extensions & Modifications
        allow_extensions: settings.dig('booking', 'allow_extensions').nil? ? true : settings.dig('booking', 'allow_extensions'),
        allow_modifications: settings.dig('booking', 'allow_modifications').nil? ? true : settings.dig('booking', 'allow_modifications'),

        # Existing
        require_approval: settings.dig('booking', 'require_approval').nil? ? true : settings.dig('booking', 'require_approval'),
        auto_confirm: settings.dig('booking', 'auto_confirm').nil? ? false : settings.dig('booking', 'auto_confirm')
      },

      cancellation: {
        # Basic Policy
        allow_cancellation: settings.dig('cancellation', 'allow_cancellation').nil? ? true : settings.dig('cancellation', 'allow_cancellation'),
        cancellation_window_hours: settings.dig('cancellation', 'cancellation_window_hours') || 24,
        cancellation_fee_percentage: settings.dig('cancellation', 'cancellation_fee_percentage') || 10.0,

        # Tiered Policy
        use_tiered_policy: settings.dig('cancellation', 'use_tiered_policy').nil? ? false : settings.dig('cancellation', 'use_tiered_policy'),
        tiered_policy: settings.dig('cancellation', 'tiered_policy') || [
          { hours_before_start: 168, fee_percentage: 0 },    # 7 days: 0%
          { hours_before_start: 72, fee_percentage: 25 },    # 3 days: 25%
          { hours_before_start: 24, fee_percentage: 50 },    # 1 day: 50%
          { hours_before_start: 0, fee_percentage: 100 }     # Same day: 100%
        ],

        full_refund_if_cancelled_by_hours: settings.dig('cancellation', 'full_refund_if_cancelled_by_hours') || 48
      },

      maintenance: {
        default_maintenance_interval_days: settings.dig('maintenance', 'default_maintenance_interval_days') || 90,
        require_maintenance_notes: settings.dig('maintenance', 'require_maintenance_notes') || true,
        maintenance_buffer_hours: settings.dig('maintenance', 'maintenance_buffer_hours') || 24
      },

      inventory: {
        reserve_inventory_percentage: settings.dig('inventory', 'reserve_inventory_percentage') || 0,
        auto_release_reserved_hours: settings.dig('inventory', 'auto_release_reserved_hours') || 24,
        overbooking_tolerance_percentage: settings.dig('inventory', 'overbooking_tolerance_percentage') || 0
      },

      notifications: {
        booking_confirmation: settings.dig('notifications', 'booking_confirmation').nil? ? true : settings.dig('notifications', 'booking_confirmation'),
        booking_reminder: settings.dig('notifications', 'booking_reminder').nil? ? true : settings.dig('notifications', 'booking_reminder'),
        payment_received: settings.dig('notifications', 'payment_received').nil? ? true : settings.dig('notifications', 'payment_received'),
        overdue_payment: settings.dig('notifications', 'overdue_payment').nil? ? true : settings.dig('notifications', 'overdue_payment')
      }
    }
  end
end
