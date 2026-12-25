FactoryBot.define do
  factory :stock_location do
    store
    location_type do
      code_type = store.code_types.find_by(code: CodeType::LOCATION_TYPE) ||
                  create(:code_type, store:, code: CodeType::LOCATION_TYPE)
      create(:code_value, code_type:, name: "冷蔵")
    end
    sequence(:name) { |n| "冷蔵庫#{n}" }
  end
end
