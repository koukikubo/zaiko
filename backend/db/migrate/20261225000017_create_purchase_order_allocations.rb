class CreatePurchaseOrderAllocations < ActiveRecord::Migration[8.1]
  def change
    create_table :purchase_order_allocations do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :purchase_order_line_id, null: false
      t.bigint :stock_location_item_id, null: false
      t.decimal :planned_quantity, precision: 12, scale: 3, null: false # 在庫単位
      t.boolean :from_unchecked, null: false, default: false
      t.timestamps

      t.index [ :purchase_order_line_id, :stock_location_item_id ], unique: true
      t.index [ :store_id, :id ], unique: true
      t.check_constraint "planned_quantity > 0", name: "purchase_order_allocations_planned_quantity_positive"
    end

    { purchase_order_lines: :purchase_order_line_id, stock_location_items: :stock_location_item_id }
      .each do |table, column|
        add_foreign_key :purchase_order_allocations, table, column: [ :store_id, column ],
                                                            primary_key: [ :store_id, :id ], on_delete: :restrict
      end
  end
end
