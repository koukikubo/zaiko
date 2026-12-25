FactoryBot.define do
  # 既定は「移動で入った」。元の記録も理由も要らない、いちばん単純な種類
  factory :inventory_ledger_entry do
    store
    item { association :item, store: }
    stock_location { association :stock_location, store: }
    recorded_by { association :staff, store: }
    business_date { Date.new(2026, 12, 16) }
    entry_type { "transfer_in" }
    quantity { 10 }
    unit_cost { 106.6667 }
    operation_id { SecureRandom.uuid }
  end
end
