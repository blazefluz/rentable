FactoryBot.define do
  factory :quote do
    booking { nil }
    quote_number { "MyString" }
    valid_until { "2026-03-01" }
    status { 1 }
    notes { "MyText" }
    terms { "MyText" }
    subtotal_cents { 1 }
    subtotal_currency { "MyString" }
    tax_cents { 1 }
    tax_currency { "MyString" }
    total_cents { 1 }
    total_currency { "MyString" }
    accepted_at { "2026-03-01 20:02:05" }
    declined_at { "2026-03-01 20:02:05" }
    decline_reason { "MyText" }
    converted_to_booking_at { "2026-03-01 20:02:05" }
  end
end
