FactoryBot.define do
  factory :stock_location_item do
    store
    item { association :item, store: }
    stock_location { association :stock_location, store: }
  end
end
