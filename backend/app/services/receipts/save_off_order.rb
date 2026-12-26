# 発注にない納品（FR-07）の検品を、手入力の明細で作る・作り直す。在庫に入るのは仕分完了（Receipts::Complete）のとき。
#
# lines: [ { supplier_item_id:, stock_location_item_id:, received_quantity: 在庫単位,
#            unit_price: 手入力の単価（マスタが 0 のときだけ使う） } ]
module Receipts
  class SaveOffOrder
    # 新しく作る。同じ番号（画面が作る）の2回目は、先に作った検品を返す
    def self.create(store:, supplier:, staff:, lines:, idempotency_key:, now:)
      raise ServiceError::Forbidden unless staff.works_at?(store.id)

      Receipt.transaction do
        store = Store.lock.find(store.id)
        existing = Receipt.find_by(store:, idempotency_key:, purchase_order_id: nil)
        next existing if existing

        supplier = Supplier.where(store:, active: true).find(supplier.id)
        receipt = Receipt.create!(store:, supplier:, idempotency_key:, business_date: BusinessDate.at(now, store:))
        receipt.tap { new(it, lines).create_lines }
      end
    end

    # 明細をまるごと入れ替える。画面で開いた後に変わっていたら StaleObjectError を投げる
    def self.replace(receipt:, staff:, lines:)
      raise ServiceError::Forbidden unless staff.works_at?(receipt.store_id)

      Receipt.transaction do
        locked = Receipt.lock.find(receipt.id)
        raise ServiceError::Conflict, "発注外の、仕分け中の検品だけ直せます" if locked.completed? || locked.purchase_order_id
        raise ActiveRecord::StaleObjectError.new(receipt, "update") if locked.lock_version != receipt.lock_version

        locked.lines.destroy_all
        new(locked, lines).create_lines
        locked.tap(&:touch) # 版も上がる
      end
    end

    def initialize(receipt, lines)
      @receipt = receipt
      @lines = lines
    end

    # 有効なマスタだけを使う。別の店舗・別の仕入先のものは RecordNotFound
    def create_lines
      supplier_items = SupplierItem.where(store_id: @receipt.store_id, supplier_id: @receipt.supplier_id, active: true)
                                   .joins(:item).where(items: { active: true }).find(ids(:supplier_item_id)).index_by(&:id)
      placements = StockLocationItem.where(store_id: @receipt.store_id, active: true).joins(:stock_location)
                                    .where(stock_locations: { active: true }).find(ids(:stock_location_item_id)).index_by(&:id)
      @lines.each do |line|
        create_line(supplier_items.fetch(line[:supplier_item_id].to_i), placements.fetch(line[:stock_location_item_id].to_i), line)
      end
    end

    private

    def ids(key) = @lines.map { it[key].to_i }.uniq

    def create_line(supplier_item, placement, line)
      unit_price = supplier_item.unit_price.positive? ? supplier_item.unit_price : line[:unit_price].presence || 0
      record = @receipt.lines.build(store_id: @receipt.store_id, supplier_item:, stock_location_id: placement.stock_location_id,
                                    planned_quantity: 0, received_quantity: line[:received_quantity], unit_price:)
      # 数える場所（置き場所と定数）にない商品を入れると、夜の在庫チェックで数えられない
      record.errors.add(:supplier_item, :wrong_item) if placement.item_id != supplier_item.item_id
      raise ActiveRecord::RecordInvalid, record if record.errors.any?

      record.save!
    end
  end
end
