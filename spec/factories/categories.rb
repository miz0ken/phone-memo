FactoryBot.define do
  factory :category do
    title { "MyString" }
    visibility { :published }
    sort_order { 1 }
  end
end
