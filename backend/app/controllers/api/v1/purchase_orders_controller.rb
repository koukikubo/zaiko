module Api
  module V1
    # 発注書（FR-17）
    class PurchaseOrdersController < BaseController
      access :session, :index, :show
      access :operator, :cancel

      # 新しい順。status で絞れる（例: 届くのを待っている発注は issued）
      def index
        orders = scope.preload(:supplier).order(business_date: :desc, id: :desc)
        orders = orders.where(status: params[:status].to_s) if params[:status].present?
        render_page(:purchase_orders, orders) { summary(it) }
      end

      def show = render_order(scope.find(params[:id]))

      def cancel = render_order(PurchaseOrders::Cancel.call(purchase_order: scope.find(params[:id]), staff: current_operator))

      private

      def scope = PurchaseOrder.where(store: current_store)

      def summary(order)
        order.slice(:id, :business_date, :delivery_date, :status, :issued_at).merge(supplier: order.supplier.slice(:id, :name))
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
