module Api
  module V1
    # 基本コードマスタの選択肢（FR-19）。コード（数字5桁）は自動で振るので受け取らない
    class CodeValuesController < MastersController
      PERMITTED = %i[parent_id name note decimal_places sort_order active].freeze
      REFERENCES = { parent_id: :code_values }.freeze
      FIELDS = [ *PERMITTED, :code, :system_key, :system_reserved ].freeze

      private

      def code_type = @code_type ||= current_store.code_types.find(params[:code_type_id])
      def scope = code_type.code_values.order(:sort_order, :code)
      def create_record(attributes) = CodeValues::Create.call(code_type:, attributes:)
    end
  end
end
