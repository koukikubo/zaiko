# 発注案（FR-17）。在庫チェックの残りと定数から、商品ごとの発注数と振り分け予定の案を作る。
# 同じ夜にすでに発注した分は差し引く。発注し忘れた物を追加するときに、同じ物をもう一度すすめないため。
# 読むだけで、何も保存しない。保存は PurchaseOrders::Issue で行う。
module PurchaseOrderProposal
  # allocations の key は StockLocationItem
  Line = Data.define(:supplier_item, :quantity, :allocations)
  # items_without_supplier: 不足しているのに、通常の仕入先が決まっていない商品
  Result = Data.define(:lines, :items_without_supplier)

  def self.call(store:, business_date:)
    counted = CountedQuantities.call(store:, business_date:)
    ordered = OrderedQuantities.call(store:, business_date:)
    supplier_items = primary_supplier_items(store)
    result = Result.new(lines: [], items_without_supplier: [])

    placements(store).group_by(&:item).each do |item, item_placements|
      supplier_item = supplier_items[item.id]
      calculated = calculate(item_placements, counted, ordered, supplier_item&.units_per_purchase || 1)
      next if calculated.quantity.zero?
      next result.items_without_supplier << item if supplier_item.nil?

      result.lines << Line.new(supplier_item:, **calculated.to_h)
    end
    result
  end

  def self.calculate(placements, counted, ordered, units_per_purchase)
    slots = placements.map do |placement|
      # 残りに足すと「数えていない」と「0」が区別できなくなるので、定数から引く
      par = placement.par_quantity - ordered[placement.id]
      PurchaseOrders::CalculateItem::Slot.new(key: placement, par:, remaining: counted[placement.id],
                                              order: placement.allocation_order, main_stock: placement.stock_location.is_main_stock)
    end
    PurchaseOrders::CalculateItem.call(slots:, units_per_purchase:)
  end

  def self.placements(store)
    StockLocationItem.where(store:, active: true).joins(:item, :stock_location).preload(:item, :stock_location)
                     .where(items: { active: true }, stock_locations: { active: true }).order("items.code", :id)
  end

  def self.primary_supplier_items(store)
    SupplierItem.where(store:, active: true, is_primary: true).joins(:supplier).where(suppliers: { active: true })
                .preload(:supplier, :item, :purchase_unit).index_by(&:item_id)
  end
  private_class_method :calculate, :placements, :primary_supplier_items
end
