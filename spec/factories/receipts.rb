FactoryBot.define do
  factory :receipt do
    booking { nil }
    receipt_number { "MyString" }
    issue_date { "2026-03-02" }
    payment { nil }
    amount_cents { 1 }
    amount_currency { "MyString" }
    payment_method { "MyString" }
    notes { "MyText" }
  end
end
