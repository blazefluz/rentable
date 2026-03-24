FactoryBot.define do
  factory :tax_rate do
    sequence(:name) { |n| "Tax Rate #{n}" }
    sequence(:tax_code) { |n| "TAX-#{n.to_s.rjust(5, '0')}" }
    tax_type { :sales_tax }
    calculation_method { :percentage }
    application_method { :add_to }
    rate { BigDecimal("0.08") }  # Use BigDecimal to match database type
    country { "US" }
    state { nil }
    city { nil }
    zip_code_pattern { nil }
    active { true }
    start_date { Date.today }
    end_date { nil }
    applies_to_shipping { false }
    applies_to_deposits { false }
    minimum_amount_cents { nil }
    maximum_amount_cents { nil }
    compound { false }
    position { 1 }
    rate_cents { nil }
    component_type { :composite }
    parent_tax_rate { nil }
    is_default { false }
    is_product_default { false }
    is_customer_default { false }
    description { nil }

    association :company

    # Convert rate to BigDecimal if it's passed as Float
    after(:build) do |tax_rate|
      tax_rate.start_date ||= Date.today

      # Ensure rate is BigDecimal
      if tax_rate.rate.is_a?(Float) || tax_rate.rate.is_a?(Integer)
        tax_rate.rate = BigDecimal(tax_rate.rate.to_s)
      end
    end
  end
end
