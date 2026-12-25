FactoryBot.define do
  factory :supplier_item do
    store
    supplier { association :supplier, store: }
    item { association :item, store: }
    purchase_unit { item.base_unit }
  end
end
