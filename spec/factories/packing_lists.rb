FactoryBot.define do
  factory :packing_list do
    booking { nil }
    packing_list_number { "MyString" }
    issue_date { "2026-03-02" }
    packed_by { "MyString" }
    verified_by { "MyString" }
    notes { "MyText" }
    status { 1 }
  end
end
