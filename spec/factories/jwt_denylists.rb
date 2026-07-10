FactoryBot.define do
  factory :jwt_denylist do
    sequence(:jti) { |n| "token_#{n}" }
    exp { 1.hour.from_now }
  end
end
