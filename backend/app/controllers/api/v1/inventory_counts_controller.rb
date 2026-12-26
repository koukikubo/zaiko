module Api
  module V1
    # 夜の在庫チェック（FR-17）。始める → 途中保存 → 確定。業務日付と記録者はサーバーで決める
    class InventoryCountsController < BaseController
      access :session, :index, :show
      access :operator, :create, :update, :confirm

      # 今日の在庫チェック。保管場所ごとの進み具合を見る
      def index
        counts = scope.where(business_date: BusinessDate.at(now, store: current_store)).order(:stock_location_id)
        render json: { inventory_counts: counts.map { summary(it) } }
      end

      def show = render_count(scope.find(params[:id]))

      # すでに始めていれば、それを返す（入力の途中は消えない）
      def create
        stock_location = current_store.stock_locations.where(active: true).find(params.expect(:stock_location_id))
        render_count(InventoryCounts::Start.call(stock_location:, staff: current_operator, now:))
      end

      def update
        lines = expect_lines(:id, :counted_quantity)
        render_count(InventoryCounts::SaveDraft.call(inventory_count: with_sent_version(scope), staff: current_operator, lines:))
      end

      def confirm
        render_count(InventoryCounts::Confirm.call(inventory_count: with_sent_version(scope), staff: current_operator, now:))
      end

      private

      def scope = InventoryCount.where(store: current_store)
      def summary(count) = count.slice(:id, :stock_location_id, :business_date, :status, :confirmed_at, :lock_version)

      def render_count(count)
        lines = count.lines.includes(stock_location_item: { item: :base_unit }).order(:id).map do |line|
          item = line.stock_location_item.item
          { **line.slice(:id, :stock_location_item_id, :book_quantity, :counted_quantity).symbolize_keys,
            item: item.slice(:id, :name), unit: item.base_unit.name, decimal_places: item.base_unit.quantity_places }
        end
        render json: { inventory_count: { **summary(count).symbolize_keys, lines: } }
      end
    end
  end
end
