# 商品の「通常の仕入先」を切り替える（FR-02・FR-04）。
#
# 通常の仕入先は商品ごとに1件なので、1つのトランザクションで古い方を外してから新しい方を付ける。
# 2人が同時に切り替えても順に通るよう、先に商品の行に鍵をかける。
module SupplierItems
  class MakePrimary
    def self.call(...) = new(...).call

    def initialize(supplier_item:)
      @supplier_item = supplier_item
    end

    # 通常にした SupplierItem を返す。読んだ後に別の人が直していたら StaleObjectError を投げ、何も変えない。
    def call
      SupplierItem.transaction do
        @supplier_item.item.lock!
        # 鍵をかけた後に DB から読み直して確かめる（渡された行の値は古いかもしれない）
        current = SupplierItem.find(@supplier_item.id)
        next current if current.is_primary?
        raise ActiveRecord::StaleObjectError.new(@supplier_item, "update") if current.lock_version != @supplier_item.lock_version

        clear_current_primary
        current.update!(is_primary: true)
        current
      end
    end

    private

    # 外す行も「変更」なので、楽観ロックの版を上げる（画面で開いていた人の保存を 409 にする）
    def clear_current_primary
      SupplierItem.where(item_id: @supplier_item.item_id, is_primary: true)
                  .update_all([ "is_primary = false, lock_version = lock_version + 1, updated_at = ?", Time.current ])
    end
  end
end
