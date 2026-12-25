# 夜の在庫チェックを確定し、残りと帳簿の差を台帳に記録する（FR-17）。
#
# 1. 確定する人を確かめる  2. 店舗 → 在庫チェックの順に鍵をかける  3. すでに確定済みなら何もせず返す
# 4. 業務日付と、仕分けが済んでいない納品がないかを確かめる
# 5. 帳簿を今の台帳から計算し直し、差が 0 でない明細を台帳へ書く  6. 確定する
module InventoryCounts
  class Confirm
    def self.call(...) = new(...).call

    def initialize(inventory_count:, staff:, now:)
      @given = inventory_count
      @staff = staff
      @now = now
    end

    # 確定した在庫チェックを返す。画面で開いた後に変わっていたら StaleObjectError を投げる。
    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@given.store_id)

      InventoryCount.transaction do
        store = Store.lock.find(@given.store_id)
        count = InventoryCount.lock.find(@given.id)
        next count if count.confirmed?
        raise ActiveRecord::StaleObjectError.new(@given, "update") if count.lock_version != @given.lock_version

        check_preconditions(store, count)
        record_differences(count)
        count.update!(status: "confirmed", confirmed_at: @now)
        count
      end
    end

    private

    # 前日分を後から確定すると、区切りの後に入った仕入と混ざって帳簿が狂う。
    # 確定しなかった日の差は、次に数えた夜の差に含まれる。
    def check_preconditions(store, count)
      today = BusinessDate.at(@now, store:)
      raise ServiceError::Conflict, "#{count.business_date} の在庫チェックは締め切りました" if count.business_date != today

      pending = PendingDeliveries.call(store:, business_date: today)
      raise ServiceError::PreconditionFailed.new(pending) if pending.any?
    end

    def record_differences(count)
      lines = count.lines.includes(:stock_location_item).order(:id).lock.to_a
      items = lines.map { it.stock_location_item.item_id }
      books = StockQuantities.call(store: count.store, items:, stock_locations: count.stock_location_id)
      costs = ItemUnitCosts.call(items:)
      shared = { store_id: count.store_id, stock_location_id: count.stock_location_id, business_date: count.business_date,
                 operation_id: SecureRandom.uuid, recorded_by: @staff }

      lines.zip(items).each do |line, item_id|
        line.update!(book_quantity: books[[ item_id, count.stock_location_id ]])
        next if line.difference.nil? || line.difference.zero?

        InventoryLedgerEntry.create!(**shared, entry_type: "nightly_count", inventory_count_line: line, item_id:,
                                               quantity: line.difference, unit_cost: costs[item_id])
      end
    end
  end
end
