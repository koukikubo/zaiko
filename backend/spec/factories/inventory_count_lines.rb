FactoryBot.define do
  factory :inventory_count_line do
    store
    stock_location_item { association :stock_location_item, store: }
    inventory_count { association :inventory_count, store:, stock_location: stock_location_item.stock_location }
    book_quantity { 5 }
  end
end
