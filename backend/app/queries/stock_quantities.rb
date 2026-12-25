# 在庫数の計算（FR-12）。在庫数は列に持たず、受払台帳の数量の合計で求める。
#
#   StockQuantities.call(store:)                 # 今の数
#   StockQuantities.call(store:, as_of: date)    # その業務日付の終わりの数
#   => { [商品ID, 保管場所ID] => 数量 }  記録のない組み合わせは 0
#
# 画面の行ごとに呼ばず、まとめて1回だけ呼ぶ（行の数だけ SQL が走るのを防ぐ）。
module StockQuantities
  def self.call(store:, as_of: nil, items: nil, stock_locations: nil)
    entries = InventoryLedgerEntry.where(store:)
    entries = entries.where(business_date: ..as_of) if as_of
    entries = entries.where(item: items) unless items.nil?
    entries = entries.where(stock_location: stock_locations) unless stock_locations.nil?

    quantities = entries.group(:item_id, :stock_location_id).sum(:quantity)
    quantities.default = BigDecimal(0)
    quantities
  end
end
