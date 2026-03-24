FactoryBot.define do
  factory :document_number_sequence do
    company { nil }
    sequence_type { 1 }
    prefix { "MyString" }
    current_number { 1 }
    year_reset { false }
    format_pattern { "MyString" }
  end
end
