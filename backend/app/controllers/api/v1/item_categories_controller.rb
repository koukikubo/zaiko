module Api
  module V1
    # 商品カテゴリ（FR-02）。階層（depth）は親から決まるので受け取らない
    class ItemCategoriesController < MastersController
      PERMITTED = %i[parent_id name sort_order active].freeze
      REFERENCES = { parent_id: :item_categories }.freeze
      FIELDS = [ *PERMITTED, :depth ].freeze

      private

      def scope = current_store.item_categories.order(:depth, :sort_order, :id)
    end
  end
end
