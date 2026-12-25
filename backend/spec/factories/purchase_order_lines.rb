FactoryBot.define do
  factory :purchase_order_line do
    store
    purchase_order { association :purchase_order, store: }
    supplier_item { association :supplier_item, store:, supplier: purchase_order.supplier }
    quantity { 2 }
    item_name_snapshot { "生ビール樽" }
    purchase_unit_name_snapshot { "ケース" }
    units_per_purchase_snapshot { 12 }
    unit_price_snapshot { 1280 }
  end
end
