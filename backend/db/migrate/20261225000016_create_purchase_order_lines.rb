class CreatePurchaseOrderLines < ActiveRecord::Migration[8.1]
  def change
    create_table :purchase_order_lines do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :purchase_order_id, null: false
      t.bigint :supplier_item_id, null: false
      t.decimal :quantity, precision: 12, scale: 3, null: false # 仕入単位
      # 発注書の控え。マスタを後で変えても、送った発注書を再現できる
      t.string :item_name_snapshot, limit: 100, null: false
      t.string :purchase_unit_name_snapshot, limit: 50, null: false
      t.decimal :units_per_purchase_snapshot, precision: 12, scale: 3, null: false
      t.decimal :unit_price_snapshot, precision: 12, scale: 2, null: false
      t.timestamps

      t.index [ :purchase_order_id, :supplier_item_id ], unique: true
      t.index [ :store_id, :id ], unique: true
      t.check_constraint "quantity > 0", name: "purchase_order_lines_quantity_positive"
    end

    { purchase_orders: :purchase_order_id, supplier_items: :supplier_item_id }.each do |table, column|
      add_foreign_key :purchase_order_lines, table, column: [ :store_id, column ],
                                                    primary_key: [ :store_id, :id ], on_delete: :restrict
    end
  end
end
