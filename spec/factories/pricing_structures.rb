FactoryBot.define do
  factory :pricing_structure do
    company
    sequence(:name) { |n| "Pricing Structure #{n}" }
    description { "Standard tiered pricing for rental equipment" }
    active { true }
    deleted_at { nil }

    trait :with_tiers do
      after(:create) do |structure|
        create(:pricing_tier, pricing_structure: structure, min_duration: 1, max_duration: 1, position: 0)
        create(:pricing_tier, pricing_structure: structure, min_duration: 2, max_duration: 3, position: 1)
        create(:pricing_tier, pricing_structure: structure, min_duration: 4, max_duration: nil, position: 2)
      end
    end

    trait :inactive do
      active { false }
    end

    trait :deleted do
      deleted_at { 1.day.ago }
      active { false }
    end
  end
end
