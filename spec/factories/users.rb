FactoryBot.define do
  factory :user do
    # メールアドレスは重複できないので、作るたびに番号を変える
    sequence(:email_address) { |n| "admin#{n}@example.com" }
    password { "password" }
  end
end
