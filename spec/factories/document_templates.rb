FactoryBot.define do
  factory :document_template do
    template_type { 1 }
    name { "MyString" }
    description { "MyText" }
    content { "MyText" }
    custom_css { "MyText" }
    variables { "" }
    active { false }
    default { false }
    company { nil }
  end
end
