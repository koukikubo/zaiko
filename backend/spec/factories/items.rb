FactoryBot.define do
  factory :item do
    store
    item_category { association :item_category, store: }
    base_unit do
      code_type = store.code_types.find_by(code: CodeType::UNIT) || create(:code_type, store:, code: CodeType::UNIT)
      create(:code_value, code_type:, name: "本")
    end
    sequence(:code) { |n| format("%05d", n) }
    name { "生ビール樽" }
    name_kana { "なまびーるたる" }
  end
end
