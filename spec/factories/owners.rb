FactoryBot.define do
  factory :owner do
    sequence(:name) { |n| Faker::Name.name }
    organization
    user { nil }

    trait :with_user do
      user { association :user, organization: organization }
    end

    trait :with_properties do
      after(:create) do |owner|
        create_list(:property, 2, owner: owner, organization: owner.organization)
      end
    end
  end
end
