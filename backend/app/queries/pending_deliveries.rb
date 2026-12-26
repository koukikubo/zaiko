# 仕分けが済んでいない納品（FR-17・FR-18）。1つでもあれば、夜の在庫チェックは始められない。
#
# 検品（receipts）だけでは判定しない。検品は仕分け画面を開いたときに作られるので、だれも開かなかった日を
# 見逃すため、届く日を迎えた発注書の状態も見る。
# 在庫チェックのサービスでは、店舗の行に鍵をかけた後に呼ぶ（先に見ると、直後の変更をすり抜ける）。
module PendingDeliveries
  Result = Data.define(:purchase_orders, :receipts) do
    def any? = purchase_orders.any? || receipts.any?

    # API のエラーの details。どの仕入先の、どの発注書・検品が残っているか
    def to_details
      (purchase_orders + receipts).map { { type: it.model_name.element, id: it.id, supplier_name: it.supplier.name } }
    end
  end

  def self.call(store:, business_date:)
    Result.new(
      purchase_orders: PurchaseOrder.issued.where(store:, delivery_date: ..business_date).order(:delivery_date, :id).to_a,
      receipts: Receipt.sorting.where(store:).order(:id).to_a
    )
  end
end
