# 商品ごとの、在庫単位あたりの今の単価。仕入先が決まらない記録（在庫チェックの差・ロスなど）で使う。
#
#   ItemUnitCosts.call(items:)  # => { 商品ID => 単価 }  単価がなければ 0
#
# 通常の仕入先の単価を使う。なければ、最後に単価を変えた有効な仕入先のもの。
module ItemUnitCosts
  def self.call(items:)
    costs = SupplierItem.where(item: items, active: true).where("unit_price > 0")
                        .select("DISTINCT ON (item_id) *")
                        .order(:item_id, is_primary: :desc, price_updated_at: :desc, id: :desc)
                        .to_h { [ it.item_id, it.cost_per_base_unit ] }
    costs.default = BigDecimal(0)
    costs
  end
end
