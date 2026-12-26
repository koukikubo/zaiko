# ロスを登録し、台帳から減らす（FR-10）。
#
# 帳簿の在庫より多いロスも、わかったうえなら登録できる。昼に場所を移した物は帳簿に載らないことがあり、
# 止めてしまうと、本当に捨てた分を記録できないため。帳簿のずれは、夜の在庫チェックで直る。
module InventoryLedgerEntries
  class RecordLoss
    def self.call(...) = new(...).call

    # quantity: 減った数（プラス）、operation_id: 画面が作る番号（二度押しを防ぐ）、
    # acknowledged: 人が確かめた項目（exceeds_stock・already_counted）
    def initialize(stock_location_item:, quantity:, reason_code:, staff:, operation_id:, now:, acknowledged: [])
      @placement = stock_location_item
      @quantity = quantity
      @reason_code = reason_code
      @staff = staff
      @operation_id = operation_id
      @now = now
      @acknowledged = acknowledged.map(&:to_sym)
    end

    # 台帳の行を返す。同じ番号ですでに登録していれば、それを返す
    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@placement.store_id)

      InventoryLedgerEntry.transaction do
        store = Store.lock.find(@placement.store_id)
        existing = InventoryLedgerEntry.find_by(store:, operation_id: @operation_id, entry_type: "loss")
        next existing if existing

        entry = build_entry(store).tap(&:validate!)
        warnings = warnings_for(entry).reject { it[:code].in?(@acknowledged) }
        raise ServiceError::ConfirmationRequired.new(warnings) if warnings.any?

        entry.tap(&:save!)
      end
    end

    private

    def build_entry(store)
      InventoryLedgerEntry.new(store:, business_date: BusinessDate.at(@now, store:), entry_type: "loss", quantity: -@quantity, reason_code: @reason_code,
                               operation_id: @operation_id, recorded_by: @staff,
                               **@placement.slice(:item_id, :stock_location_id).symbolize_keys,
                               unit_cost: ItemUnitCosts.call(items: @placement.item_id)[@placement.item_id])
    end

    def warnings_for(entry)
      stock_quantity = StockQuantities.call(store: entry.store, items: entry.item_id, stock_locations: entry.stock_location_id)
                                      .values.first || BigDecimal(0)
      # 数えた残りには、数える前のロスがもう入っている。もう一度引くと二重になる
      counted = CountedQuantities.call(store: entry.store, business_date: entry.business_date).key?(@placement.id)
      [ ({ code: :exceeds_stock, stock_quantity: } if stock_quantity < @quantity), ({ code: :already_counted } if counted) ].compact
    end
  end
end
