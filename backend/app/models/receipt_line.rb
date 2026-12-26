# 検品の明細。入れた場所ごとに1行。数はどちらも在庫単位、単価は仕入単位あたり。
# 発注外の納品（FR-07）は振り分け予定を持たず、予定数は 0。
class ReceiptLine < ApplicationRecord
  belongs_to :store
  belongs_to :receipt
  belongs_to :purchase_order_allocation, optional: true
  belongs_to :stock_location
  belongs_to :supplier_item
  belongs_to :diff_code, class_name: "CodeValue", optional: true, inverse_of: false

  validates :purchase_order_allocation_id, uniqueness: true, allow_nil: true
  validates :planned_quantity, :received_quantity, numericality: { greater_than_or_equal_to: 0, less_than: 10**9 }
  validates :unit_price, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }
  validates :received_quantity, decimal_places: -> { it.supplier_item&.item&.base_unit },
                                if: -> { persisted? || purchase_order_allocation.nil? }
  validates :diff_code, presence: true, if: -> { purchase_order_allocation && received_quantity != planned_quantity }
  validates :planned_quantity, comparison: { equal_to: 0 }, unless: :purchase_order_allocation
  validates :diff_code, code_value_type: CodeType::RECEIPT_DIFF
  validate if: -> { receipt && purchase_order_allocation } do
    ordered = purchase_order_allocation.purchase_order_line
    errors.add(:purchase_order_allocation, :wrong_order) if ordered.purchase_order_id != receipt.purchase_order_id
    errors.add(:supplier_item, :wrong_item) if ordered.supplier_item_id != supplier_item_id
  end
end
