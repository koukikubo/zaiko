FactoryBot.define do
  factory :purchase_order do
    store
    supplier { association :supplier, store: }
    business_date { Date.new(2026, 12, 15) }
    delivery_date { business_date + 1 }

    trait :issued do
      status { "issued" }
      issued_by { association :staff, store: }
      issued_at { Time.current }
    end
  end
end
