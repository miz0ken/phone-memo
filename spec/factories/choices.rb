FactoryBot.define do
  factory :choice do
    association :question
    content { "MyString" }
    sort_order { 1 }
  end
end
