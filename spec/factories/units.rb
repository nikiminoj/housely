FactoryBot.define do
  factory :unit do
    sequence(:unit_number) { |n| "#{n}" }
    property
    status { :vacant }
    market_rent_cents { 150_000 } # $1500.00

    trait :occupied do
      status { :occupied }
    end

    trait :unavailable do
      status { :unavailable }
    end

    trait :high_rent do
      market_rent_cents { 300_000 } # $3000.00
    end

    trait :low_rent do
      market_rent_cents { 75_000 } # $750.00
    end
  end
end
