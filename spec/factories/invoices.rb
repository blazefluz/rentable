FactoryBot.define do
  factory :invoice do
    booking { nil }
    invoice_number { "MyString" }
    issue_date { "2026-03-02" }
    due_date { "2026-03-02" }
    status { 1 }
    subtotal_cents { 1 }
    subtotal_currency { "MyString" }
    tax_cents { 1 }
    tax_currency { "MyString" }
    total_cents { 1 }
    total_currency { "MyString" }
    paid_cents { 1 }
    paid_currency { "MyString" }
    balance_cents { 1 }
    balance_currency { "MyString" }
    notes { "MyText" }
    terms { "MyText" }
    payment_instructions { "MyText" }
  end
end
