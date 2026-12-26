module Api
  module V1
    # 朝の検品・仕分け（FR-18）。開く → 違う行だけ直す → 仕分完了
    # 発注外の納品（FR-07）は、手入力の明細で作る（off_order）→ 仕分完了
    class ReceiptsController < BaseController
      OFF_ORDER_KEYS = %i[supplier_item_id stock_location_item_id received_quantity unit_price].freeze

      access :session, :pending, :show, :shortage
      access :operator, :create, :update, :complete, :off_order, :replace_lines

      # 届く日を迎えて、仕分けが済んでいない発注書・検品
      def pending
        business_date = BusinessDate.at(now, store: current_store)
        render json: { pending: PendingDeliveries.call(store: current_store, business_date:).to_details }
      end

      def show = render_receipt(scope.find(params[:id]))

      # 届いた数が予定より少ないとき、保管場所ごとの数の案を返す（本在庫から先に減らす）。保存はしない
      def shortage
        receipt = scope.find(params[:id])
        lines = receipt.lines.where(supplier_item_id: params.expect(:supplier_item_id))
                       .includes(:stock_location, purchase_order_allocation: :stock_location_item).order(:id).to_a
        raise ActiveRecord::RecordNotFound if lines.empty?

        received = parse_decimal(params.expect(:received_quantity))
        problem = shortage_problem(lines, received)
        return render_error(422, :validation_failed, details: [ { field: :received_quantity, code: problem } ]) if problem

        quantities = Receipts::DistributeShortage.call(slots: lines.map { shortage_slot(it) }, received:)
        render json: { lines: quantities.map { |id, received_quantity| { id:, received_quantity: } } }
      end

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

      def off_order
        supplier = current_store.suppliers.where(active: true).find(params.expect(:supplier_id))
        receipt = Receipts::SaveOffOrder.create(store: current_store, supplier:, staff: current_operator, now:,
                                                lines: expect_lines(*OFF_ORDER_KEYS), idempotency_key: params.expect(:idempotency_key))
        render_receipt(receipt, status: :created)
      end

      def replace_lines
        lines = expect_lines(*OFF_ORDER_KEYS)
        render_receipt(Receipts::SaveOffOrder.replace(receipt: with_sent_version(scope), staff: current_operator, lines:))
      end

      private

      def scope = Receipt.where(store: current_store)

      def shortage_problem(lines, received)
        return :out_of_plan unless received&.between?(0, lines.sum(&:planned_quantity))

        :too_many_decimals if received.scale > lines.first.supplier_item.item.base_unit.quantity_places
      end

      def shortage_slot(line)
        Receipts::DistributeShortage::Slot.new(key: line.id, planned: line.planned_quantity,
                                               order: line.purchase_order_allocation&.stock_location_item&.allocation_order.to_i,
                                               main_stock: line.stock_location.is_main_stock)
      end

      def render_receipt(receipt, status: :ok)
        lines = receipt.lines.includes(:stock_location, supplier_item: { item: :base_unit }).order(:id).map { line_json(it) }
        render status:, json: { receipt: {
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
