require 'rails_helper'

RSpec.describe "Api::V1::Companies", type: :request do
  let(:company) { create(:company) }
  let(:admin_user) { create(:user, company: company, role: :admin) }
  let(:auth_headers) { { 'Authorization' => "Bearer #{admin_user.generate_jwt}" } }

  before do
    ActsAsTenant.current_tenant = company
  end

  describe "GET /api/v1/companies/settings" do
    context "with default settings" do
      it "returns comprehensive settings structure with defaults" do
        get "/api/v1/companies/settings", headers: auth_headers

        expect(response).to have_http_status(:success)
        json = JSON.parse(response.body)

        # Payment settings
        expect(json['settings']['payment']).to include(
          'require_security_deposit' => false,
          'security_deposit_type' => 'percentage',
          'security_deposit_percentage' => 20.0,
          'payment_terms_days' => 0,
          'payment_due_timing' => 'upfront',
          'allow_partial_payment' => false
        )

        # Fees settings
        expect(json['settings']['fees']).to include(
          'late_fee_calculation_method' => 'flat',
          'damage_fee_type' => 'percentage',
          'damage_fee_percentage' => 100.0,
          'cleaning_fee_cents' => 0,
          'restocking_fee_percentage' => 0.0
        )

        # Booking settings
        expect(json['settings']['booking']).to include(
          'minimum_booking_hours' => 24,
          'maximum_booking_days' => 365,
          'booking_lead_time_hours' => 24,
          'buffer_time_hours' => 2,
          'allow_same_day_booking' => false,
          'allow_extensions' => true
        )

        # Cancellation settings
        expect(json['settings']['cancellation']).to include(
          'use_tiered_policy' => false,
          'allow_cancellation' => true
        )
        expect(json['settings']['cancellation']['tiered_policy']).to be_an(Array)
        expect(json['settings']['cancellation']['tiered_policy'].length).to eq(4)

        # Inventory settings
        expect(json['settings']['inventory']).to include(
          'reserve_inventory_percentage' => 0,
          'auto_release_reserved_hours' => 24,
          'overbooking_tolerance_percentage' => 0
        )
      end
    end

    context "with custom settings" do
      before do
        company.update_settings!({
          payment: {
            security_deposit_type: 'fixed',
            security_deposit_fixed_cents: 50000,
            payment_terms_days: 30
          },
          fees: {
            late_fee_calculation_method: 'compound',
            cleaning_fee_cents: 2500
          },
          booking: {
            booking_lead_time_hours: 48,
            buffer_time_hours: 4
          }
        })
      end

      it "returns custom settings values" do
        get "/api/v1/companies/settings", headers: auth_headers

        json = JSON.parse(response.body)

        expect(json['settings']['payment']['security_deposit_type']).to eq('fixed')
        expect(json['settings']['payment']['security_deposit_fixed_cents']).to eq(50000)
        expect(json['settings']['payment']['payment_terms_days']).to eq(30)
        expect(json['settings']['fees']['late_fee_calculation_method']).to eq('compound')
        expect(json['settings']['fees']['cleaning_fee_cents']).to eq(2500)
        expect(json['settings']['booking']['booking_lead_time_hours']).to eq(48)
        expect(json['settings']['booking']['buffer_time_hours']).to eq(4)
      end
    end

    describe "Payment Settings" do
      context "percentage-based security deposit" do
        before do
          company.update_settings!({
            payment: {
              require_security_deposit: true,
              security_deposit_type: 'percentage',
              security_deposit_percentage: 50.0
            }
          })
        end

        it "returns percentage deposit configuration" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['payment']).to include(
            'require_security_deposit' => true,
            'security_deposit_type' => 'percentage',
            'security_deposit_percentage' => 50.0
          )
        end
      end

      context "fixed security deposit" do
        before do
          company.update_settings!({
            payment: {
              require_security_deposit: true,
              security_deposit_type: 'fixed',
              security_deposit_fixed_cents: 100000
            }
          })
        end

        it "returns fixed deposit amount" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['payment']).to include(
            'security_deposit_type' => 'fixed',
            'security_deposit_fixed_cents' => 100000
          )
        end
      end

      context "per-item security deposit" do
        before do
          company.update_settings!({
            payment: {
              security_deposit_type: 'per_item',
              security_deposit_per_item_cents: 25000
            }
          })
        end

        it "returns per-item deposit amount" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['payment']).to include(
            'security_deposit_type' => 'per_item',
            'security_deposit_per_item_cents' => 25000
          )
        end
      end

      context "payment terms and timing" do
        before do
          company.update_settings!({
            payment: {
              payment_terms_days: 30,
              payment_due_timing: 'on_delivery',
              allow_partial_payment: true
            }
          })
        end

        it "returns Net 30 payment terms with delivery timing" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['payment']).to include(
            'payment_terms_days' => 30,
            'payment_due_timing' => 'on_delivery',
            'allow_partial_payment' => true
          )
        end
      end
    end

    describe "Fees Settings" do
      context "late fee calculation methods" do
        it "supports flat rate late fees" do
          company.update_settings!({
            fees: {
              late_fee_calculation_method: 'flat',
              late_fee_daily_rate_cents: 5000,
              late_fee_grace_period_hours: 24
            }
          })

          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['fees']).to include(
            'late_fee_calculation_method' => 'flat',
            'late_fee_daily_rate_cents' => 5000,
            'late_fee_grace_period_hours' => 24
          )
        end

        it "supports tiered late fees" do
          company.update_settings!({
            fees: { late_fee_calculation_method: 'tiered' }
          })

          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['fees']['late_fee_calculation_method']).to eq('tiered')
        end

        it "supports compound late fees" do
          company.update_settings!({
            fees: { late_fee_calculation_method: 'compound' }
          })

          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['fees']['late_fee_calculation_method']).to eq('compound')
        end
      end

      context "damage fees" do
        it "supports percentage-based damage fees" do
          company.update_settings!({
            fees: {
              damage_fee_type: 'percentage',
              damage_fee_percentage: 75.0
            }
          })

          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['fees']).to include(
            'damage_fee_type' => 'percentage',
            'damage_fee_percentage' => 75.0
          )
        end

        it "supports fixed damage fees" do
          company.update_settings!({
            fees: {
              damage_fee_type: 'fixed',
              damage_fee_fixed_cents: 50000
            }
          })

          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['fees']).to include(
            'damage_fee_type' => 'fixed',
            'damage_fee_fixed_cents' => 50000
          )
        end
      end

      context "cleaning and restocking fees" do
        before do
          company.update_settings!({
            fees: {
              cleaning_fee_cents: 7500,
              restocking_fee_percentage: 15.0
            }
          })
        end

        it "returns cleaning and restocking fee configuration" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['fees']).to include(
            'cleaning_fee_cents' => 7500,
            'restocking_fee_percentage' => 15.0
          )
        end
      end
    end

    describe "Booking Settings" do
      context "duration constraints" do
        before do
          company.update_settings!({
            booking: {
              minimum_booking_hours: 48,
              maximum_booking_days: 180
            }
          })
        end

        it "returns min 48hrs, max 180 days constraints" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['booking']).to include(
            'minimum_booking_hours' => 48,
            'maximum_booking_days' => 180
          )
        end
      end

      context "lead time and buffer time" do
        before do
          company.update_settings!({
            booking: {
              booking_lead_time_hours: 72,
              buffer_time_hours: 6,
              allow_same_day_booking: false
            }
          })
        end

        it "returns 72hr lead time with 6hr buffer" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['booking']).to include(
            'booking_lead_time_hours' => 72,
            'buffer_time_hours' => 6,
            'allow_same_day_booking' => false
          )
        end
      end

      context "same-day booking enabled" do
        before do
          company.update_settings!({
            booking: {
              booking_lead_time_hours: 2,
              allow_same_day_booking: true
            }
          })
        end

        it "allows same-day bookings with 2hr lead time" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['booking']).to include(
            'booking_lead_time_hours' => 2,
            'allow_same_day_booking' => true
          )
        end
      end

      context "extensions and modifications" do
        before do
          company.update_settings!({
            booking: {
              allow_extensions: false,
              allow_modifications: false
            }
          })
        end

        it "disables extensions and modifications" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['booking']).to include(
            'allow_extensions' => false,
            'allow_modifications' => false
          )
        end
      end
    end

    describe "Cancellation Settings" do
      context "basic flat-rate cancellation policy" do
        before do
          company.update_settings!({
            cancellation: {
              allow_cancellation: true,
              use_tiered_policy: false,
              cancellation_window_hours: 48,
              cancellation_fee_percentage: 25.0
            }
          })
        end

        it "returns flat 25% fee with 48hr window" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['cancellation']).to include(
            'allow_cancellation' => true,
            'use_tiered_policy' => false,
            'cancellation_window_hours' => 48,
            'cancellation_fee_percentage' => 25.0
          )
        end
      end

      context "tiered cancellation policy" do
        before do
          company.update_settings!({
            cancellation: {
              use_tiered_policy: true,
              tiered_policy: [
                { hours_before_start: 336, fee_percentage: 0 },   # 14 days: 0%
                { hours_before_start: 168, fee_percentage: 10 },  # 7 days: 10%
                { hours_before_start: 72, fee_percentage: 35 },   # 3 days: 35%
                { hours_before_start: 24, fee_percentage: 60 },   # 1 day: 60%
                { hours_before_start: 0, fee_percentage: 100 }    # Same day: 100%
              ]
            }
          })
        end

        it "returns graduated fee structure" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['cancellation']['use_tiered_policy']).to be true
          expect(json['settings']['cancellation']['tiered_policy'].length).to eq(5)
          expect(json['settings']['cancellation']['tiered_policy'][0]).to include(
            'hours_before_start' => 336,
            'fee_percentage' => 0
          )
          expect(json['settings']['cancellation']['tiered_policy'][4]).to include(
            'hours_before_start' => 0,
            'fee_percentage' => 100
          )
        end
      end

      context "no cancellations allowed" do
        before do
          company.update_settings!({
            cancellation: { allow_cancellation: false }
          })
        end

        it "disables all cancellations" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['cancellation']['allow_cancellation']).to be false
        end
      end
    end

    describe "Inventory Settings" do
      context "reserve inventory for VIP/emergency bookings" do
        before do
          company.update_settings!({
            inventory: {
              reserve_inventory_percentage: 20,
              auto_release_reserved_hours: 12
            }
          })
        end

        it "reserves 20% with 12hr auto-release" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['inventory']).to include(
            'reserve_inventory_percentage' => 20,
            'auto_release_reserved_hours' => 12
          )
        end
      end

      context "overbooking tolerance" do
        before do
          company.update_settings!({
            inventory: { overbooking_tolerance_percentage: 10 }
          })
        end

        it "allows 10% overbooking" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['inventory']['overbooking_tolerance_percentage']).to eq(10)
        end
      end

      context "no inventory management" do
        it "defaults to zero for all inventory settings" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['inventory']).to include(
            'reserve_inventory_percentage' => 0,
            'overbooking_tolerance_percentage' => 0
          )
        end
      end
    end

    describe "Maintenance Settings" do
      context "custom maintenance intervals" do
        before do
          company.update_settings!({
            maintenance: {
              default_maintenance_interval_days: 60,
              require_maintenance_notes: true,
              maintenance_buffer_hours: 48
            }
          })
        end

        it "returns 60-day interval with 48hr buffer" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['maintenance']).to include(
            'default_maintenance_interval_days' => 60,
            'require_maintenance_notes' => true,
            'maintenance_buffer_hours' => 48
          )
        end
      end
    end

    describe "Notification Settings" do
      context "custom notification preferences" do
        before do
          company.update_settings!({
            notifications: {
              booking_confirmation: true,
              booking_reminder: false,
              payment_received: true,
              overdue_payment: true
            }
          })
        end

        it "returns notification configuration" do
          get "/api/v1/companies/settings", headers: auth_headers
          json = JSON.parse(response.body)

          expect(json['settings']['notifications']).to include(
            'booking_confirmation' => true,
            'booking_reminder' => false,
            'payment_received' => true,
            'overdue_payment' => true
          )
        end
      end
    end
  end
end
