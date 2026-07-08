FactoryBot.define do
  factory :jwt_denylist do
    sequence(:jti) { |n| "token_#{n}" }
  end
end
