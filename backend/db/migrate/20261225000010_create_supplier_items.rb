class CreateSupplierItems < ActiveRecord::Migration[8.1]
  def change
    create_table :supplier_items do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :supplier_id, null: false
      t.bigint :item_id, null: false
      t.bigint :purchase_unit_code_id, null: false
      t.decimal :units_per_purchase, precision: 12, scale: 3, null: false, default: 1
      t.decimal :unit_price, precision: 12, scale: 2, null: false, default: 0
      t.boolean :is_primary, null: false, default: false
      t.boolean :active, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :supplier_id, :item_id ], unique: true
      t.index [ :store_id, :id ], unique: true
      # 通常の仕入先は商品ごとに1件（is_primary の行だけで一意）
      t.index :item_id, unique: true, where: "is_primary", name: "index_supplier_items_one_primary_per_item"
      t.check_constraint "units_per_purchase > 0", name: "supplier_items_units_per_purchase_positive"
      t.check_constraint "unit_price >= 0", name: "supplier_items_unit_price_non_negative"
    end

    # 店舗境界: 別の店舗の仕入先・商品・選択肢を指すと DB が拒否する
    { suppliers: :supplier_id, items: :item_id, code_values: :purchase_unit_code_id }.each do |table, column|
      add_foreign_key :supplier_items, table, column: [ :store_id, column ],
                                              primary_key: [ :store_id, :id ], on_delete: :restrict
    end
  end
end
