# 振り分け予定。発注明細を、入れる保管場所ごとに分けた数（在庫単位）。
# 「予定の合計 ＝ 発注数 × 入数」は複数の行にまたがるので、発注のサービス（Step 10）で守る。
class PurchaseOrderAllocation < ApplicationRecord
  belongs_to :store
  belongs_to :purchase_order_line
  belongs_to :stock_location_item

  validates :stock_location_item_id, uniqueness: { scope: :purchase_order_line_id }
  validates :planned_quantity, numericality: { greater_than: 0, less_than: 10**9 }
  validates :planned_quantity, decimal_places: -> { it.stock_location_item&.item&.base_unit }
  validates :from_unchecked, inclusion: { in: [ true, false ] }
  validate :destination_must_be_for_same_item

  private

  def destination_must_be_for_same_item
    return if purchase_order_line&.supplier_item.nil? || stock_location_item.nil?
    return if purchase_order_line.supplier_item.item_id == stock_location_item.item_id

    errors.add(:stock_location_item, :wrong_item)
  end
end
