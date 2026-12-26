module Api
  module V1
    # 発注書（FR-17）。保存すると発行済みになる。業務日付・届く日・確定した単価はサーバーで決める
    class PurchaseOrdersController < BaseController
      LINE_KEYS = [ :supplier_item_id, :quantity, :unit_price,
                    { allocations: [ %i[stock_location_item_id planned_quantity] ] } ].freeze

      access :session, :index, :show, :sheet
      access :operator, :create, :cancel

      # 新しい順。status で絞れる（例: 届くのを待っている発注は issued）
      def index
        orders = scope.preload(:supplier, :cancelled_by).order(business_date: :desc, id: :desc)
        orders = orders.where(status: params[:status].to_s) if params[:status].present?
        render_page(:purchase_orders, orders) { summary(it) }
      end

      def show = render_order(scope.find(params[:id]))

      # FAX で送る発注書（PDF）。取り消した発注書を、まちがえて送らないよう断る
      def sheet
        order = scope.find(params[:id])
        raise ServiceError::Conflict, "#{order.status} の発注書は印刷できません" unless order.issued? || order.received?

        report = Reports::OrderSheet.new(order)
        send_data report.to_pdf, filename: report.filename, type: :pdf, disposition: :inline
      end

      def create
        known_order_ids = Array(params.permit(known_order_ids: [])[:known_order_ids]).map(&:to_i)
        orders = PurchaseOrders::Issue.call(store: current_store, staff: current_operator, lines: sent_lines, now:, known_order_ids:)
        render status: :created, json: { purchase_orders: orders.map { summary(it) } }
      end

      def cancel = render_order(PurchaseOrders::Cancel.call(purchase_order: scope.find(params[:id]), staff: current_operator, now:))

      private

      def scope = PurchaseOrder.where(store: current_store)

      def sent_lines
        expect_lines(*LINE_KEYS).map do |line|
          allocations = Array(line[:allocations]).map { it.merge(stock_location_item_id: it[:stock_location_item_id].to_i) }
          line.merge(supplier_item_id: line[:supplier_item_id].to_i, allocations:)
        end
      end

      def summary(order)
        order.slice(:id, :business_date, :sequence, :delivery_date, :status, :issued_at, :cancelled_at)
             .merge(supplier: order.supplier.slice(:id, :name), cancelled_by: order.cancelled_by&.slice(:id, :name))
      end

      def render_order(order)
        lines = order.lines.includes(allocations: { stock_location_item: :stock_location }).order(:id).map do |line|
          { **line.slice(:id, :supplier_item_id, :quantity).symbolize_keys, item_name: line.item_name_snapshot,
            purchase_unit: line.purchase_unit_name_snapshot, unit_price: line.unit_price_snapshot,
            allocations: line.allocations.map do |allocation|
              { stock_location: allocation.stock_location_item.stock_location.slice(:id, :name),
                planned_quantity: allocation.planned_quantity, from_unchecked: allocation.from_unchecked }
            end }
        end
        render json: { purchase_order: { **summary(order).symbolize_keys, lines: } }
      end
    end
  end
end
