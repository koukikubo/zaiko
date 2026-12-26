module Api
  module V1
    # 仕入先マスタ（FR-03）
    class SuppliersController < MastersController
      FIELDS = %i[name name_kana addressee fax_number phone_number order_method_code_id active lock_version].freeze

      private

      def scope = current_store.suppliers.order(:name_kana, :id)
    end
  end
end
