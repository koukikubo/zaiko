# 仕分け画面を開いたときに、検品とその明細の下書きを作る（FR-18）。
#
# 明細は、前夜に決めた振り分け予定をそのまま写す（入れた数 ＝ 予定数）。画面では違う行だけ直せばよい。
# 2人が同時に開いても、店舗の行の鍵で順に通り、検品は発注書1枚につき1件のまま。
module Receipts
  class Start
    def self.call(...) = new(...).call

    def initialize(purchase_order:, idempotency_key:, now:)
      @purchase_order = purchase_order
      @idempotency_key = idempotency_key
      @now = now
    end

    # 検品を返す。すでにあれば、それを返すだけで何も変えない（直した途中の数を消さない）。
    def call
      Receipt.transaction do
        store = Store.lock.find(@purchase_order.store_id)
        order = PurchaseOrder.lock.find(@purchase_order.id)
        existing = Receipt.find_by(purchase_order: order)
        next existing if existing
        raise ServiceError::Conflict, "発行済みの発注書だけ仕分けできます: #{order.status}" unless order.issued?

        create_draft(store, order)
      end
    end

    private

    def create_draft(store, order)
      receipt = Receipt.create!(store:, purchase_order: order, supplier: order.supplier,
                                business_date: BusinessDate.at(@now, store:), idempotency_key: @idempotency_key)
      order.allocations.includes(:stock_location_item, purchase_order_line: :supplier_item).order(:id).each do |allocation|
        supplier_item = allocation.purchase_order_line.supplier_item
        receipt.lines.create!(store:, purchase_order_allocation: allocation, supplier_item:,
                              stock_location_id: allocation.stock_location_item.stock_location_id,
                              planned_quantity: allocation.planned_quantity,
                              received_quantity: allocation.planned_quantity, unit_price: supplier_item.unit_price)
      end
      receipt
    end
  end
end
