module Api
  module V1
    # 今夜の発注案（FR-17）。在庫チェックの残りと定数から計算して見せるだけで、何も保存しない
    class PurchaseOrderProposalsController < BaseController
      access :session, :show

      def show
        business_date = BusinessDate.at(now, store: current_store)
        proposal = PurchaseOrderProposal.call(store: current_store, business_date:)
        render json: {
          business_date:, delivery_date: BusinessDate.next_open_day(business_date, store: current_store),
          lines: proposal.lines.map { line_json(it) },
          items_without_supplier: proposal.items_without_supplier.map { it.slice(:id, :name) }
        }
      end

      private

      def line_json(line)
        supplier_item = line.supplier_item
        { supplier_item_id: supplier_item.id, supplier: supplier_item.supplier.slice(:id, :name),
          item: supplier_item.item.slice(:id, :name), purchase_unit: supplier_item.purchase_unit.name,
          units_per_purchase: supplier_item.units_per_purchase, unit_price: supplier_item.unit_price,
          quantity: line.quantity.to_s, allocations: line.allocations.map { allocation_json(it) } }
      end

      def allocation_json(allocation)
        placement = allocation.key
        { stock_location_item_id: placement.id, stock_location: placement.stock_location.slice(:id, :name),
          planned_quantity: allocation.planned.to_d, from_unchecked: allocation.from_unchecked }
      end
    end
  end
end
