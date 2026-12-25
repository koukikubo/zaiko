FactoryBot.define do
  factory :supplier_item do
    store
    supplier { association :supplier, store: }
    item { association :item, store: }
    purchase_unit { item.base_unit }

    # 単価を指定したときは、変えた人も記録する
    after(:build) do |supplier_item|
      next unless supplier_item.unit_price.positive?

      supplier_item.change_unit_price(supplier_item.unit_price, staff: create(:staff, store: supplier_item.store))
    end
  end
end
