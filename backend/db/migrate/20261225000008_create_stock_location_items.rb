class CreateStockLocationItems < ActiveRecord::Migration[8.1]
  def change
    create_table :stock_location_items do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :item_id, null: false
      t.bigint :stock_location_id, null: false
      t.decimal :par_quantity, precision: 12, scale: 3, null: false, default: 0
      t.integer :allocation_order, null: false, default: 0
      t.boolean :active, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :item_id, :stock_location_id ], unique: true
      t.index [ :store_id, :id ], unique: true
      t.index [ :store_id, :stock_location_id ] # 場所ごとの在庫チェックの一覧と、外部キーの確認用
      t.check_constraint "par_quantity >= 0", name: "stock_location_items_par_quantity_non_negative"
    end

    # 店舗境界: 別の店舗の商品・保管場所を指すと DB が拒否する
    add_foreign_key :stock_location_items, :items, column: [ :store_id, :item_id ],
                                                   primary_key: [ :store_id, :id ], on_delete: :restrict
    add_foreign_key :stock_location_items, :stock_locations, column: [ :store_id, :stock_location_id ],
                                                             primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
