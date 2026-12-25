# 受払台帳。在庫が増えた・減った記録を1行ずつ足していく。在庫数は、この表の数量の合計で求める。
class InventoryLedgerEntry < ApplicationRecord
  belongs_to :store
  belongs_to :item
  belongs_to :stock_location
  belongs_to :receipt_line, optional: true
  belongs_to :inventory_count_line, optional: true
  belongs_to :reason_code, class_name: "CodeValue", optional: true, inverse_of: false
  belongs_to :reverses_entry, class_name: "InventoryLedgerEntry", optional: true, inverse_of: false
  belongs_to :recorded_by, class_name: "Staff", foreign_key: :recorded_by_staff_id, inverse_of: false

  validates :business_date, :operation_id, presence: true
  validates :unit_cost, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }
end
