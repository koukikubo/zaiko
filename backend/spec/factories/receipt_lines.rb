FactoryBot.define do
  factory :receipt_line do
    store
    receipt { association :receipt, store:, purchase_order: purchase_order_allocation&.purchase_order_line&.purchase_order }
    purchase_order_allocation { association :purchase_order_allocation, store: }
    stock_location { purchase_order_allocation.stock_location_item.stock_location }
    supplier_item { purchase_order_allocation.purchase_order_line.supplier_item }
    planned_quantity { 24 }
    received_quantity { planned_quantity }
    unit_price { 1280 }
  end
end
