FactoryBot.define do
  factory :user do
    name { "テスト太郎" }
    # メールアドレスは重複できないため、作るたびに番号を変える
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }
    password_confirmation { password }
  end
end
