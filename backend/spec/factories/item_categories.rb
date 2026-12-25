FactoryBot.define do
  factory :item_category do
    store { parent&.store || association(:store) }
    sequence(:name) { |n| "カテゴリ#{n}" }
  end
end
