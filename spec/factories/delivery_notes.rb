FactoryBot.define do
  factory :delivery_note do
    booking { nil }
    delivery_note_number { "MyString" }
    issue_date { "2026-03-02" }
    delivery_date { "2026-03-02 05:22:18" }
    delivered_by { "MyString" }
    received_by { "MyString" }
    signature { "MyText" }
    notes { "MyText" }
    status { 1 }
  end
end
