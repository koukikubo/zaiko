# 仕分け表（FR-18）。届く日の納品を、入れる保管場所ごとに並べる。仕分けする人は、これを見て置くだけでよい。
# from_unchecked: 前の晩に数えなかったので、いつもの量で決めた予定（「未確認」と表示する）。
# 数は発注のときに決めた振り分け予定。取り消した発注書は出さない。
module Reports
  class SortingSheet
    Place = Data.define(:name, :lines)
    Line = Data.define(:item, :quantity, :unit, :supplier, :from_unchecked)

    def initialize(store:, delivery_date:)
      @store = store
      @delivery_date = delivery_date
    end

    def places
      @places ||= allocations.group_by { it.stock_location_item.stock_location }.map do |location, found|
        Place.new(name: location.name, lines: found.map { line(it) })
      end
    end

    private

    def allocations
      PurchaseOrderAllocation.where(store: @store).joins(purchase_order_line: :purchase_order)
                             .where(purchase_orders: { delivery_date: @delivery_date, status: %w[issued received] })
                             .joins(stock_location_item: %i[stock_location item])
                             .preload(purchase_order_line: { purchase_order: :supplier },
                                      stock_location_item: [ :stock_location, { item: :base_unit } ])
                             .order("stock_locations.sort_order", "stock_locations.id", "items.code", :id)
    end

    def line(allocation)
      item = allocation.stock_location_item.item
      Line.new(item: item.name, quantity: allocation.planned_quantity, unit: item.base_unit.name,
               supplier: allocation.purchase_order_line.purchase_order.supplier.name, from_unchecked: allocation.from_unchecked)
    end
  end
end
