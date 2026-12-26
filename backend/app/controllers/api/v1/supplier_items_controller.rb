module Api
  module V1
    # 商品仕入時設定（FR-04）。仕入先・仕入単位・入数・単価。商品と仕入先の組は、登録した後は変えない
    class SupplierItemsController < MastersController
      PERMITTED = %i[supplier_id item_id purchase_unit_code_id units_per_purchase unit_price active].freeze
      REFERENCES = { supplier_id: :suppliers, item_id: :items, purchase_unit_code_id: :code_values }.freeze
      FIELDS = [ *PERMITTED, :is_primary, :price_updated_by_staff_id, :price_updated_at, :lock_version ].freeze

      access :manager, :make_primary

      # 商品の「通常の仕入先」をこれに切り替える
      def make_primary
        record = scope.find(params[:id])
        verify_version(record)
        render_record(SupplierItems::MakePrimary.call(supplier_item: record))
      end

      private

      def scope
        filter = params.permit(:item_id, :supplier_id) if action_name == "index"
        current_store.supplier_items.where(filter.to_h).order(:item_id, :id)
      end

      def create_record(attributes) = save(scope.new(attributes.except(:unit_price)), attributes)

      def update_record(record, attributes)
        record.assign_attributes(attributes.except(:item_id, :supplier_id, :unit_price))
        record.is_primary = false unless record.active? # 無効にした仕入先を「通常」のままにしない
        save(record, attributes)
      end

      # 単価を変えた人と日時も一緒に残す
      def save(record, attributes)
        record.change_unit_price(attributes[:unit_price], staff: current_operator) if attributes.key?(:unit_price)
        record.tap(&:save!)
      end
    end
  end
end
