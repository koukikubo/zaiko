# 在庫チェックの明細。帳簿の数（台帳の合計）と、数えた残りを並べて持つ。
# 残りの NULL は「数えていない」で、0（数えたら無かった）とは区別する。
class InventoryCountLine < ApplicationRecord
  belongs_to :store
  belongs_to :inventory_count
  belongs_to :stock_location_item

  validates :stock_location_item_id, uniqueness: { scope: :inventory_count_id }
  validates :book_quantity, numericality: { greater_than: -10**9, less_than: 10**9 }
  validates :counted_quantity, numericality: { greater_than_or_equal_to: 0, less_than: 10**9 }, allow_nil: true
  validates :counted_quantity, decimal_places: -> { it.stock_location_item&.item&.base_unit }
  validate :item_must_be_in_counted_location

  # 残り − 帳簿。数えていなければ nil。昼に補充を受けた場所ではプラスにもなる
  def difference = counted_quantity && counted_quantity - book_quantity

  private

  def item_must_be_in_counted_location
    return if inventory_count.nil? || stock_location_item.nil?
    return if inventory_count.stock_location_id == stock_location_item.stock_location_id

    errors.add(:stock_location_item, :wrong_location)
  end
end
