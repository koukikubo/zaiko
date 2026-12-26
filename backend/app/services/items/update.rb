# 商品を変える（FR-02）。
#
# 在庫単位は、発注・在庫チェックなどで使った後は変えられない（Item の検証）。確かめている間に
# それらが記録されないよう、同じく店舗の行に鍵をかけて順番に通す。
module Items
  class Update
    def self.call(item:, attributes:)
      Item.transaction do
        Store.lock.find(item.store_id)
        item.update!(attributes)
        item
      end
    end
  end
end
