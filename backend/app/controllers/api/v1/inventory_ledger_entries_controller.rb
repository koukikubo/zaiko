module Api
  module V1
    # 受払台帳の照会・ロス登録（FR-10）・訂正（FR-11）。記録は直さず、打ち消す行と正しい行を足す
    class InventoryLedgerEntriesController < BaseController
      # すでに訂正された行か。一覧で行ごとに SQL を流さないよう、一緒に読む
      WITH_CORRECTED = <<~SQL.squish.freeze
        inventory_ledger_entries.*,
        EXISTS (SELECT 1 FROM inventory_ledger_entries r WHERE r.reverses_entry_id = inventory_ledger_entries.id) AS corrected
      SQL

      access :session, :index
      access :operator, :record_loss
      access :manager, :correct

      # 新しい順。商品・保管場所・業務日付・種類で絞れる
      def index
        filter = params.permit(:item_id, :stock_location_id, :business_date, :entry_type).to_h.compact_blank
        entries = scope.where(filter).select(WITH_CORRECTED).order(id: :desc)
        render_page(:inventory_ledger_entries, entries.preload(:item, :stock_location, :recorded_by, :reason_code)) { to_json_hash(it) }
      end

      def record_loss
        stock_location_item = StockLocationItem.where(store: current_store).find(params.expect(:stock_location_item_id))
        entry = InventoryLedgerEntries::RecordLoss.call(
          stock_location_item:, quantity: sent_quantity(:quantity), reason_code: sent_reason, staff: current_operator, now:,
          operation_id: params.expect(:operation_id), acknowledged: Array(params.permit(acknowledged: [])[:acknowledged])
        )
        render status: :created, json: { inventory_ledger_entry: to_json_hash(entry) }
      end

      def correct
        entry = scope.find(params[:id])
        added = InventoryLedgerEntries::Correct.call(entry:, correct_quantity: sent_quantity(:correct_quantity),
                                                     reason_code: sent_reason, staff: current_operator, now:)

        render status: :created, json: { inventory_ledger_entries: added.map { to_json_hash(it) } }
      end

      private

      def scope = InventoryLedgerEntry.where(store: current_store)
      def sent_reason = current_store.code_values.find(params.expect(:reason_code_id))
      def sent_quantity(key) = parse_decimal(params.expect(key)) || raise(ActionController::BadRequest)

      def to_json_hash(entry)
        { **entry.slice(:id, :business_date, :entry_type, :quantity, :unit_cost, :reverses_entry_id, :created_at).symbolize_keys,
          item: entry.item.slice(:id, :name), stock_location: entry.stock_location.slice(:id, :name),
          recorded_by: entry.recorded_by.slice(:id, :name), reason: entry.reason_code&.name,
          corrected: entry.has_attribute?(:corrected) && entry.corrected }
      end
    end
  end
end
