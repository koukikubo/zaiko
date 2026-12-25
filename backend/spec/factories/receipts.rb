FactoryBot.define do
  factory :receipt do
    store
    purchase_order { association :purchase_order, :issued, store: }
    supplier { purchase_order&.supplier || association(:supplier, store:) }
    business_date { Date.new(2026, 12, 16) }
    idempotency_key { SecureRandom.uuid }
  end
end
