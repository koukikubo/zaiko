FactoryBot.define do
  factory :code_value do
    code_type
    store { code_type.store }
    sequence(:code) { |n| format("%05d", n) }
    name { "kg" }
  end
end
