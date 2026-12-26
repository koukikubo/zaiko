module Api
  module V1
    # 商品マスタ（FR-02）。商品コードは自動で振るので受け取らない
    class ItemsController < MastersController
      PERMITTED = %i[item_category_id base_unit_code_id name name_kana key_item active].freeze
      REFERENCES = { item_category_id: :item_categories, base_unit_code_id: :code_values }.freeze
      FIELDS = [ *PERMITTED, :code, :lock_version ].freeze

      private

      def scope
        items = current_store.items.order(:name_kana, :id)
        params[:q].present? ? items.search(params[:q].to_s) : items
      end

      def create_record(attributes) = Items::Create.call(store: current_store, attributes:)
      def update_record(item, attributes) = item.update!(attributes.except(:base_unit_code_id))
    end
  end
end
