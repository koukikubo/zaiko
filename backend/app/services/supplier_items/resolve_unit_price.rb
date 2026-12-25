# 発注・仕入で使う単価を決める（FR-04）。
#
# - マスタの単価があれば、それを使う（手入力の単価は使わない）
# - マスタが 0 円（未設定）なら、手入力の単価を使い、その単価でマスタを最新にする
# - どちらもなければ 0 を返す（金額は未定のまま）
#
# 発注・仕入のサービスのトランザクションの中で呼ぶ想定。2つの発注が同時に「マスタは 0」と読んで
# 別々の単価を書かないよう、先に行に鍵をかけてから確かめる。
module SupplierItems
  class ResolveUnitPrice
    def self.call(...) = new(...).call

    def initialize(supplier_item:, entered_price:)
      @supplier_item = supplier_item
      @entered_price = entered_price
    end

    # 使う単価（BigDecimal）を返す。手入力の単価が不正なら ActiveRecord::RecordInvalid を投げる。
    def call
      SupplierItem.transaction do
        @supplier_item.lock!
        next @supplier_item.unit_price if @supplier_item.unit_price.positive?
        next BigDecimal(0) if @entered_price.blank?

        @supplier_item.update!(unit_price: @entered_price)
        @supplier_item.unit_price
      end
    end
  end
end
