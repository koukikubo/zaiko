FactoryBot.define do
  factory :inventory_count do
    store
    stock_location { association :stock_location, store: }
    recorded_by { association :staff, store: }
    business_date { Date.new(2026, 12, 15) }
  end
end
