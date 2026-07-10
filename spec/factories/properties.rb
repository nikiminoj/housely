FactoryBot.define do
  factory :property do
    sequence(:name) { |n| "#{Faker::Address.street_name} Property #{n}" }
    address { Faker::Address.street_address }
    city { Faker::Address.city }
    state { Faker::Address.state_abbr }
    zip_code { Faker::Address.zip }
    property_type { :residential }
    organization
    owner { nil }

    trait :commercial do
      property_type { :commercial }
    end

    trait :mixed do
      property_type { :mixed }
    end

    trait :with_owner do
      owner { association :owner, organization: organization }
    end

    trait :with_units do
      after(:create) do |property|
        create_list(:unit, 3, property: property)
      end
    end
  end
end
