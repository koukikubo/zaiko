module Api
  module V1
    # 基本コードマスタの親（FR-19）
    class CodeTypesController < MastersController
      PERMITTED = %i[code name description active].freeze
      FIELDS = [ *PERMITTED, :system_reserved ].freeze

      private

      def scope = current_store.code_types.order(:code)
    end
  end
end
