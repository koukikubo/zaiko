FactoryBot.define do
  factory :purchase_order_allocation do
    store
    purchase_order_line { association :purchase_order_line, store: }
    stock_location_item { association :stock_location_item, store:, item: purchase_order_line.supplier_item.item }
    planned_quantity { 24 }
  end
end
