FactoryBot.define do
  factory :staff_assignment do
    association :staff_role
    association :user
    association :booking
    start_date { 1.day.from_now }
    end_date { 3.days.from_now }
    status { :assigned }
    notes { "Assignment details." }
    deleted { false }

    trait :confirmed do
      status { :confirmed }
    end

    trait :in_progress do
      status { :in_progress }
    end

    trait :completed do
      status { :completed }
    end

    trait :cancelled do
      status { :cancelled }
    end
  end
end
