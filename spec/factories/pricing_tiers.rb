FactoryBot.define do
  factory :pricing_tier do
    association :pricing_structure
    min_duration { 1 }
    max_duration { 3 }
    duration_unit { :day }
    price_multiplier { BigDecimal('0.9') }
    price_per_unit_cents { nil }
    price_per_unit_currency { 'USD' }
    position { 0 }

    trait :with_fixed_price do
      price_per_unit_cents { 8000 }
      price_multiplier { nil }
    end

    trait :with_multiplier do
      price_multiplier { BigDecimal('0.8') }
      price_per_unit_cents { nil }
    end

    trait :weekly do
      duration_unit { :week }
      min_duration { 1 }
      max_duration { 4 }
    end

    trait :monthly do
      duration_unit { :month }
      min_duration { 1 }
      max_duration { nil }
    end

    trait :open_ended do
      max_duration { nil }
    end
  end
end
