module Api
  module V1
    # 置き場所と定数（FR-02・FR-06）。どの商品をどこに置くかは、登録した後は変えない（やめるときは無効にする）
    class StockLocationItemsController < MastersController
      PERMITTED = %i[item_id stock_location_id par_quantity allocation_order active].freeze
      REFERENCES = { item_id: :items, stock_location_id: :stock_locations }.freeze
      FIELDS = [ *PERMITTED, :lock_version ].freeze

      private

      def scope
        filter = params.permit(:item_id, :stock_location_id) if action_name == "index"
        current_store.stock_location_items.where(filter.to_h).order(:item_id, :allocation_order, :id)
      end

      def update_record(record, attributes) = record.update!(attributes.except(:item_id, :stock_location_id))
    end
  end
end
