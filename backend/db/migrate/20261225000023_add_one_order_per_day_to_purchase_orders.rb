class AddOneOrderPerDayToPurchaseOrders < ActiveRecord::Migration[8.1]
  def change
    add_index :purchase_orders, [ :supplier_id, :business_date ], unique: true, where: "status <> 'cancelled'",
                                                                  name: "index_purchase_orders_on_one_per_day"
  end
end
