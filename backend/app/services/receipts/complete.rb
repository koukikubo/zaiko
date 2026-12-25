# 仕分完了（FR-18）。検品の明細どおりに、各保管場所への仕入を台帳へ一度に記録する。
#
# 1. 押した人を確かめる  2. 店舗 → 発注書 → 検品 → 明細 → 商品 の順に鍵をかける
# 3. すでに完了なら何もせず返す（二度押し）  4. 明細ごとに単価を決めて台帳へ書く  5. 検品と発注書の状態を進める
# 全体で1つのトランザクションなので、途中で失敗したら何も残らない。
module Receipts
  class Complete
    def self.call(...) = new(...).call

    def initialize(receipt:, staff:, now:)
      @given = receipt
      @staff = staff
      @now = now
    end

    # 完了した検品を返す。画面で開いた後に検品が変わっていたら StaleObjectError を投げる。
    def call
      raise ServiceError::Forbidden unless @staff.active? && @staff.store_id == @given.store_id

      Receipt.transaction do
        store = Store.lock.find(@given.store_id)
        order = PurchaseOrder.lock.find(@given.purchase_order_id) if @given.purchase_order_id
        receipt = Receipt.lock.find(@given.id)
        next receipt if receipt.completed?
        raise ActiveRecord::StaleObjectError.new(@given, "update") if receipt.lock_version != @given.lock_version
        raise ServiceError::Conflict, "発注書が #{order.status} です" if order && !order.issued?

        business_date = BusinessDate.at(@now, store:)
        record_lines(receipt, business_date)
        receipt.update!(status: "completed", completed_by: @staff, completed_at: @now, business_date:)
        order&.received!
        receipt
      end
    end

    private

    def record_lines(receipt, business_date)
      lines = receipt.lines.where("received_quantity > 0").includes(:supplier_item).order(:id).lock.to_a
      # 台帳への追記は商品の行にも触れる。通常の仕入先の切り替え（商品 → 仕入時設定）と同じ順に鍵をかける
      Item.where(id: lines.map { it.supplier_item.item_id }).order(:id).lock.load
      shared = { store_id: receipt.store_id, business_date:, operation_id: SecureRandom.uuid, recorded_by: @staff }
      lines.each { |line| record(line, shared) }
    end

    def record(line, shared)
      supplier_item = line.supplier_item
      price = SupplierItems::ResolveUnitPrice.call(supplier_item:, entered_price: line.unit_price, staff: @staff)
      line.update!(unit_price: price)
      InventoryLedgerEntry.create!(**shared, entry_type: "receive", receipt_line: line, item_id: supplier_item.item_id,
                                             stock_location_id: line.stock_location_id, quantity: line.received_quantity,
                                             unit_cost: (price / supplier_item.units_per_purchase).round(4))
    end
  end
end
