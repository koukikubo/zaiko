# 発注書を取り消す（FR-17）。まちがえたときは、取り消してから出し直す。だれがいつ取り消したかを残す。
#
# 仕分けを始めた発注書は取り消せない。届いていなければ、数を 0 にして仕分完了する。
module PurchaseOrders
  class Cancel
    def self.call(...) = new(...).call

    def initialize(purchase_order:, staff:, now:)
      @given = purchase_order
      @staff = staff
      @now = now
    end

    # 取り消した発注書を返す。すでに取り消し済みなら、何もせず返す（二度押し）。
    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@given.store_id)

      PurchaseOrder.transaction do
        Store.lock.find(@given.store_id)
        order = PurchaseOrder.lock.find(@given.id)
        next order if order.cancelled?
        if order.received? || Receipt.exists?(purchase_order: order)
          raise ServiceError::Conflict, "仕分けを始めた発注書は取り消せません"
        end

        order.update!(status: "cancelled", cancelled_by: @staff, cancelled_at: @now)
        order
      end
    end
  end
end
