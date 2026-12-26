# その業務日付に、すでに発注した振り分け予定の合計（FR-17）。取り消した発注書は数えない。
#
#   OrderedQuantities.call(store:, business_date:)  # => { 置き場所の商品ID => 在庫単位の数 }  なければ 0
module OrderedQuantities
  def self.call(store:, business_date:)
    quantities = PurchaseOrderAllocation.joins(purchase_order_line: :purchase_order).where(store:)
                                        .where(purchase_orders: { business_date: }).where.not(purchase_orders: { status: "cancelled" })
                                        .group(:stock_location_item_id).sum(:planned_quantity)
    quantities.default = BigDecimal(0)
    quantities
  end
end
