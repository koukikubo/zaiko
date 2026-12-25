# 発注書を取り消す（FR-17）。1つの仕入先へは1日1枚までなので、まちがえたときは取り消してから出し直す。
#
# 仕分けを始めた発注書は取り消せない。届いていなければ、数を 0 にして仕分完了する。
module PurchaseOrders
  class Cancel
    def self.call(...) = new(...).call

    def initialize(purchase_order:, staff:)
      @given = purchase_order
      @staff = staff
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

        order.cancelled!
        order
      end
    end
  end
end
