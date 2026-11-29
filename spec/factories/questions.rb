FactoryBot.define do
  factory :question do
    association :category
    content { "MyString" }
    answer_type { 1 }
    required { false }
    sort_order { 1 }
  end
end
