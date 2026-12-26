module Api
  module V1
    # 朝の検品・仕分け（FR-18）。開く → 違う行だけ直す → 仕分完了
    class ReceiptsController < BaseController
      access :session, :pending, :show
      access :operator, :create, :update, :complete

      # 届く日を迎えて、仕分けが済んでいない発注書・検品
      def pending
        business_date = BusinessDate.at(now, store: current_store)
        render json: { pending: PendingDeliveries.call(store: current_store, business_date:).to_details }
      end

      def show = render_receipt(scope.find(params[:id]))

      # 仕分け画面を開く。すでに開いていれば、それを返す（直した途中は消えない）
      def create
        purchase_order = PurchaseOrder.where(store: current_store).find(params.expect(:purchase_order_id))
        render_receipt(Receipts::Start.call(purchase_order:, idempotency_key: SecureRandom.uuid, now:))
      end

      def update
        lines = expect_lines(:id, :received_quantity, :diff_code_id, :unit_price)
        render_receipt(Receipts::SaveDraft.call(receipt: with_sent_version(scope), staff: current_operator, lines:))
      end

      def complete
        render_receipt(Receipts::Complete.call(receipt: with_sent_version(scope), staff: current_operator, now:))
      end

      private

      def scope = Receipt.where(store: current_store)

      def render_receipt(receipt)
        lines = receipt.lines.includes(:stock_location, supplier_item: { item: :base_unit }).order(:id).map { line_json(it) }
        render json: { receipt: {
          **receipt.slice(:id, :purchase_order_id, :business_date, :status, :completed_at, :lock_version).symbolize_keys,
          supplier: receipt.supplier.slice(:id, :name), lines:
        } }
      end

      def line_json(line)
        item = line.supplier_item.item
        { **line.slice(:id, :supplier_item_id, :planned_quantity, :received_quantity, :diff_code_id, :unit_price).symbolize_keys,
          item: item.slice(:id, :name), unit: item.base_unit.name, stock_location: line.stock_location.slice(:id, :name) }
      end
    end
  end
end
