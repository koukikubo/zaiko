module Api
  module V1
    # 保管場所（FR-05）
    class StockLocationsController < MastersController
      PERMITTED = %i[location_type_code_id name is_main_stock sort_order active].freeze
      REFERENCES = { location_type_code_id: :code_values }.freeze
      FIELDS = PERMITTED

      private

      def scope = current_store.stock_locations.order(:sort_order, :id)
    end
  end
end
