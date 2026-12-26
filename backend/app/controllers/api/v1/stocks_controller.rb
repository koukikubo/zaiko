module Api
  module V1
    # 在庫照会（FR-12）。商品のコード順。商品・保管場所・商品名で絞れる
    class StocksController < BaseController
      access :session, :index

      def index
        inquiry = StockInquiry.new(store: current_store)
        placements = inquiry.placements.where(params.permit(:item_id, :stock_location_id).to_h.compact_blank)
        placements = placements.where(item: Item.search(params[:q])) if params[:q].present?
        placements = placements.preload(:stock_location, item: :base_unit).order("items.code", :id)

        render_page(:stocks, placements) do |placement|
          { stock_location_item_id: placement.id, item: placement.item.slice(:id, :code, :name), unit: placement.item.base_unit.name,
            stock_location: placement.stock_location.slice(:id, :name), par_quantity: placement.par_quantity,
            **inquiry.row(placement).to_h }
        end
      end
    end
  end
end
