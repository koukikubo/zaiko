# ロスを登録し、台帳から減らす（FR-10）。
module InventoryLedgerEntries
  class RecordLoss
    def self.call(...) = new(...).call

    # quantity: 減った数（プラス）、operation_id: 画面が作る番号（二度押しを防ぐ）
    def initialize(stock_location_item:, quantity:, reason_code:, staff:, operation_id:, now:)
      @placement = stock_location_item
      @quantity = quantity
      @reason_code = reason_code
      @staff = staff
      @operation_id = operation_id
      @now = now
    end

    # 台帳の行を返す。同じ番号ですでに登録していれば、それを返す
    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@placement.store_id)

      InventoryLedgerEntry.transaction do
        store = Store.lock.find(@placement.store_id)
        existing = InventoryLedgerEntry.find_by(store:, operation_id: @operation_id, entry_type: "loss")
        next existing if existing

        build_entry(store).tap(&:save!)
      end
    end

    private

    def build_entry(store)
      InventoryLedgerEntry.new(store:, business_date: BusinessDate.at(@now, store:), entry_type: "loss", quantity: -@quantity, reason_code: @reason_code,
                               operation_id: @operation_id, recorded_by: @staff,
                               **@placement.slice(:item_id, :stock_location_id).symbolize_keys,
                               unit_cost: ItemUnitCosts.call(items: @placement.item_id)[@placement.item_id])
    end
  end
end
