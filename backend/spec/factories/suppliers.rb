FactoryBot.define do
  factory :supplier do
    store
    sequence(:name) { |n| "仕入先#{n}" }
    name_kana { "しいれさき" }
    addressee { "御中" }
  end
end
