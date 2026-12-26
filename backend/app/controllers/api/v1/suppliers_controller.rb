module Api
  module V1
    # 仕入先マスタ（FR-03）
    class SuppliersController < MastersController
      PERMITTED = %i[name name_kana addressee fax_number phone_number order_method_code_id active].freeze
      REFERENCES = { order_method_code_id: :code_values }.freeze
      FIELDS = [ *PERMITTED, :lock_version ].freeze

      private

      def scope = current_store.suppliers.order(:name_kana, :id)
    end
  end
end
