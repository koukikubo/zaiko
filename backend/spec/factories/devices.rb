FactoryBot.define do
  factory :device do
    store
    registered_by { association :staff, store: }
    name { "店内の PC" }
  end
end
