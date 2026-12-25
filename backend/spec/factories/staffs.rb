FactoryBot.define do
  factory :staff do
    store
    sequence(:name) { |n| "スタッフ#{n}" }
    name_kana { "すたっふ" }
    password { "correct-horse-battery" }
  end
end
