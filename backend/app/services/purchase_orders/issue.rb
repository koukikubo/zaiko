# 発注を保存する（FR-17）。人が直した発注案を受け取り、仕入先ごとに発行済みの発注書を作る。
#
# lines: [ { supplier_item_id:, quantity:, unit_price: 手入力の単価（マスタが 0 のときだけ使う）,
#            allocations: [ { stock_location_item_id:, planned_quantity: } ] } ]
# known_order_ids: 画面が知っている、今夜の発注書の ID。同じ仕入先への発注書がすでにあっても、知ったうえなら追加できる。
# 業務日付・届く日・控え・「数えていない場所」の印は、サーバーで決める。1行でもまちがいがあれば、1枚も作らない。
module PurchaseOrders
  class Issue
    def self.call(...) = new(...).call

    def initialize(store:, staff:, lines:, now:, known_order_ids: [])
      @store = store
      @staff = staff
      @lines = lines
      @now = now
      @known_order_ids = known_order_ids
    end

    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@store.id)

      PurchaseOrder.transaction do
        store = Store.lock.find(@store.id)
        business_date = BusinessDate.at(@now, store:)
        load_masters(business_date)
        @lines.group_by { @supplier_items.fetch(it[:supplier_item_id]).supplier }.map do |supplier, lines|
          sequence = next_sequence(supplier, business_date)
          order = PurchaseOrder.create!(store:, supplier:, business_date:, sequence:, status: "issued", issued_by: @staff,
                                        delivery_date: BusinessDate.next_open_day(business_date, store:), issued_at: @now)
          lines.each { create_line(order, it) }
          order
        end
      end
    end

    private

    # この店舗の有効なマスタだけを読む。見つからなければ RecordNotFound（別の店舗の ID も同じ）
    def load_masters(business_date)
      supplier_item_ids = @lines.pluck(:supplier_item_id).uniq
      placement_ids = @lines.flat_map { it[:allocations] }.pluck(:stock_location_item_id).uniq
      active = SupplierItem.where(store: @store, active: true).joins(:supplier, :item)
                           .where(suppliers: { active: true }, items: { active: true })
      # 単価を決めるときに仕入時設定へ鍵をかけるので、先に商品へかける（architecture-policies.md §2-4）
      Item.where(id: active.where(id: supplier_item_ids).select(:item_id)).order(:id).lock.load
      @supplier_items = active.preload(:supplier, :item, :purchase_unit).find(supplier_item_ids).index_by(&:id)
      @placements = StockLocationItem.where(store: @store, active: true).joins(:stock_location)
                                     .where(stock_locations: { active: true }).find(placement_ids).index_by(&:id)
      @counted = CountedQuantities.call(store: @store, business_date:)
    end

    # 画面が知らない発注書があれば断る。二度押しや、2人が同じ発注を出したときに、二重に注文しないため
    def next_sequence(supplier, business_date)
      orders = PurchaseOrder.where(supplier:, business_date:)
      if orders.where.not(status: "cancelled").where.not(id: @known_order_ids).exists?
        raise ServiceError::Conflict, "#{supplier.name} への #{business_date} の発注書はすでにあります"
      end

      orders.maximum(:sequence).to_i + 1
    end

    def create_line(order, attributes)
      supplier_item = @supplier_items.fetch(attributes[:supplier_item_id])
      unit_price = SupplierItems::ResolveUnitPrice.call(supplier_item:, entered_price: attributes[:unit_price], staff: @staff)
      line = order.lines.create!(store: order.store, supplier_item:, quantity: attributes[:quantity],
                                 item_name_snapshot: supplier_item.item.name, unit_price_snapshot: unit_price,
                                 purchase_unit_name_snapshot: supplier_item.purchase_unit.name,
                                 units_per_purchase_snapshot: supplier_item.units_per_purchase)
      attributes[:allocations].each do |allocation|
        placement = @placements.fetch(allocation[:stock_location_item_id])
        line.allocations.create!(store: order.store, stock_location_item: placement,
                                 planned_quantity: allocation[:planned_quantity],
                                 from_unchecked: !@counted.key?(placement.id))
      end
      refuse_total_mismatch(line)
    end

    # 予定の合計が届く数（発注数 × 入数）と違うと、届いていない物が在庫に入ってしまう
    def refuse_total_mismatch(line)
      return if line.allocations.sum(&:planned_quantity) == line.quantity * line.units_per_purchase_snapshot

      line.errors.add(:allocations, :total_mismatch)
      raise ActiveRecord::RecordInvalid, line
    end
  end
end
