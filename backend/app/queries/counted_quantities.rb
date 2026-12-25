# その業務日付の、確定した在庫チェックで数えた残り（FR-17）。
#
#   CountedQuantities.call(store:, business_date:)  # => { 置き場所の商品ID => 残り }
#
# 数えていない場所は入らない（key? が false）。残りが 0 の場所は 0 で入る。
module CountedQuantities
  def self.call(store:, business_date:)
    InventoryCountLine.joins(:inventory_count).where.not(counted_quantity: nil)
                      .where(store:, inventory_counts: { business_date:, status: "confirmed" })
                      .pluck(:stock_location_item_id, :counted_quantity).to_h
  end
end
