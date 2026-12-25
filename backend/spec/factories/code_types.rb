FactoryBot.define do
  factory :code_type do
    store
    sequence(:code) { |n| "TYPE_#{n}" }
    name { "単位区分" }
  end
end
