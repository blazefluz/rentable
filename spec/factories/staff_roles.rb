FactoryBot.define do
  factory :staff_role do
    association :company
    association :booking
    name { "Stage Manager" }
    description { "Manages stage operations" }
    required_count { 2 }
    filled_count { 0 }
    status { :vacant }
    deleted { false }

    trait :partially_filled do
      filled_count { 1 }
      status { :partially_filled }
    end

    trait :filled do
      filled_count { 2 }
      status { :filled }
    end

    trait :closed do
      status { :closed }
    end
  end
end
