FactoryBot.define do
  factory :admin do
    sequence(:email) { |n| "admin#{n}@example.com" }
    password { "Password123!" }
    password_confirmation { "Password123!" }
  end
end
