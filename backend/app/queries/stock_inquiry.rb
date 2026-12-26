# 在庫照会（FR-12）。置き場所ごとの、今の数・定数との過不足・最後に数えた日時。
#
# placements で出す置き場所を絞り（ページ分けは呼ぶ側）、row で1行分の数を得る。
# 数は StockQuantities で1回だけ計算する（行ごとに SQL を流さない）。
class StockInquiry
  Row = Data.define(:quantity, :difference, :last_counted_at)

  def initialize(store:)
    @store = store
    @quantities = StockQuantities.call(store:)
    @last_counted_at = InventoryCountLine.joins(:inventory_count).where(store:, inventory_counts: { status: "confirmed" })
                                         .where.not(counted_quantity: nil)
                                         .group(:stock_location_item_id).maximum("inventory_counts.confirmed_at")
  end

  # 使わなくなった置き場所・商品・場所でも、在庫が残っていれば出す（残った物を見落とさないため）
  def placements
    all = StockLocationItem.where(store: @store).joins(:item, :stock_location)
    in_use = all.where(active: true, items: { active: true }, stock_locations: { active: true })
    left_over = all.where.not(id: in_use.select(:id)).select { quantity(it).nonzero? }
    all.where(id: in_use.select(:id)).or(all.where(id: left_over.map(&:id)))
  end

  def row(placement)
    Row.new(quantity: quantity(placement), difference: quantity(placement) - placement.par_quantity,
            last_counted_at: @last_counted_at[placement.id])
  end

  private

  def quantity(placement) = @quantities[[ placement.item_id, placement.stock_location_id ]]
end
