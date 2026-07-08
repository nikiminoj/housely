FactoryBot.define do
  factory :organization do
    sequence(:name) { |n| "#{Faker::Company.name}#{n}" }
    sequence(:subdomain) { |n| "org#{n}" }
  end
end
