# 夜の在庫チェックを始める（FR-17）。保管場所にある商品を並べ、帳簿の数を入れた下書きを作る。
#
# 残りは空（数えていない）で作る。帳簿の数をそのまま「数えた」ことにしないため。
# 仕分けが済んでいない納品があれば始めない。届いた物が帳簿にないまま数えると、後で二重に計上される。
module InventoryCounts
  class Start
    def self.call(...) = new(...).call

    def initialize(stock_location:, staff:, now:)
      @stock_location = stock_location
      @staff = staff
      @now = now
    end

    # 在庫チェックを返す。今日の分がすでにあれば、それを返すだけで何も変えない（入力の途中を消さない）。
    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@stock_location.store_id)

      InventoryCount.transaction do
        store = Store.lock.find(@stock_location.store_id)
        business_date = BusinessDate.at(@now, store:)
        existing = InventoryCount.find_by(stock_location: @stock_location, business_date:)
        next existing if existing

        pending = PendingDeliveries.call(store:, business_date:)
        raise ServiceError::PreconditionFailed.new(pending) if pending.any?

        create_draft(store, business_date)
      end
    end

    private

    def create_draft(store, business_date)
      count = InventoryCount.create!(store:, stock_location: @stock_location, business_date:, recorded_by: @staff)
      books = StockQuantities.call(store:, stock_locations: @stock_location)
      placements = @stock_location.stock_location_items.joins(:item).where(active: true, items: { active: true })
      placements.order(:id).each do |placement|
        count.lines.create!(store:, stock_location_item: placement,
                            book_quantity: books[[ placement.item_id, @stock_location.id ]])
      end
      count
    end
  end
end
