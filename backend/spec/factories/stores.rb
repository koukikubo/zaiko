FactoryBot.define do
  factory :store do
    sequence(:code) { |n| "store#{n}" }
    name { "おおさか料理浅井" }
  end
end
