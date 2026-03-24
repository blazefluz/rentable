FactoryBot.define do
  factory :staff_application do
    association :staff_role
    association :user
    status { :pending }
    notes { "I am interested in this role." }
    applied_at { Time.current }
    reviewed_at { nil }
    reviewer { nil }
    deleted { false }

    trait :approved do
      status { :approved }
      reviewed_at { Time.current }
      association :reviewer, factory: :user
    end

    trait :rejected do
      status { :rejected }
      reviewed_at { Time.current }
      association :reviewer, factory: :user
      notes { "Does not meet requirements." }
    end

    trait :withdrawn do
      status { :withdrawn }
    end

    trait :under_review do
      status { :under_review }
    end
  end
end
