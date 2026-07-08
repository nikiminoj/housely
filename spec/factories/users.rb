FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "Password123!" }
    password_confirmation { "Password123!" }
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    confirmed_at { Time.zone.now }
    role { :tenant }
    organization

    trait :admin do
      role { :admin }
    end

    trait :manager do
      role { :manager }
    end

    trait :owner do
      role { :owner }
    end

    trait :vendor do
      role { :vendor }
    end

    trait :unconfirmed do
      confirmed_at { nil }
    end

    trait :with_owner_profile do
      after(:create) do |user|
        create(:owner, user: user, organization: user.organization)
      end
    end
  end
end
