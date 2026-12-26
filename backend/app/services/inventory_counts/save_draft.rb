# 数えた残りを途中保存する（FR-17）。送られた明細だけを書き換え、確定はしない。
#
# 明細を直したときも在庫チェックの版（lock_version）を上げる。確定の画面を開いていた人が、
# 自分の見ていない数をそのまま確定するのを防ぐため。
module InventoryCounts
  class SaveDraft
    def self.call(...) = new(...).call

    # lines: [ { id:, counted_quantity: 数えた残り（空なら「数えていない」に戻す） } ]
    def initialize(inventory_count:, staff:, lines:)
      @given = inventory_count
      @staff = staff
      @lines = lines
    end

    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@given.store_id)

      InventoryCount.transaction do
        count = InventoryCount.lock.find(@given.id)
        raise ServiceError::Conflict, "確定した在庫チェックは直せません" if count.confirmed?
        raise ActiveRecord::StaleObjectError.new(@given, "update") if count.lock_version != @given.lock_version

        lines = count.lines.find(@lines.pluck(:id).uniq).index_by(&:id)
        @lines.each { lines.fetch(it[:id].to_i).update!(counted_quantity: it[:counted_quantity]) }
        count.touch # 版も上がる
        count
      end
    end
  end
end
