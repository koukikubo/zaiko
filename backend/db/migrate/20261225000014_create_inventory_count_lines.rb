class CreateInventoryCountLines < ActiveRecord::Migration[8.1]
  def change
    create_table :inventory_count_lines do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :inventory_count_id, null: false
      t.bigint :stock_location_item_id, null: false
      t.decimal :book_quantity, precision: 12, scale: 3, null: false
      t.decimal :counted_quantity, precision: 12, scale: 3 # 数えていなければ NULL
      t.timestamps

      t.index [ :inventory_count_id, :stock_location_item_id ], unique: true
      t.index [ :store_id, :id ], unique: true
      t.check_constraint "counted_quantity >= 0", name: "inventory_count_lines_counted_quantity_non_negative"
    end

    { inventory_counts: :inventory_count_id, stock_location_items: :stock_location_item_id }.each do |table, column|
      add_foreign_key :inventory_count_lines, table, column: [ :store_id, column ],
                                                     primary_key: [ :store_id, :id ], on_delete: :restrict
    end
  end
end
