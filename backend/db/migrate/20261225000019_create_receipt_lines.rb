class CreateReceiptLines < ActiveRecord::Migration[8.1]
  def change
    create_table :receipt_lines do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :receipt_id, null: false
      t.bigint :purchase_order_allocation_id # 発注外の納品は NULL
      t.bigint :stock_location_id, null: false
      t.bigint :supplier_item_id, null: false
      t.decimal :planned_quantity, precision: 12, scale: 3, null: false, default: 0 # 在庫単位
      t.decimal :received_quantity, precision: 12, scale: 3, null: false # 在庫単位
      t.bigint :diff_code_id
      t.decimal :unit_price, precision: 12, scale: 2, null: false # 仕入単位あたり
      t.timestamps

      t.index :purchase_order_allocation_id, unique: true, where: "purchase_order_allocation_id IS NOT NULL"
      t.index [ :store_id, :id ], unique: true
      t.index :receipt_id
      t.check_constraint "received_quantity >= 0", name: "receipt_lines_received_quantity_non_negative"
      t.check_constraint "received_quantity = planned_quantity OR diff_code_id IS NOT NULL",
                         name: "receipt_lines_diff_needs_reason"
    end

    { receipts: :receipt_id, purchase_order_allocations: :purchase_order_allocation_id,
      stock_locations: :stock_location_id, supplier_items: :supplier_item_id, code_values: :diff_code_id }
      .each do |table, column|
        add_foreign_key :receipt_lines, table, column: [ :store_id, column ],
                                               primary_key: [ :store_id, :id ], on_delete: :restrict
      end
  end
end
