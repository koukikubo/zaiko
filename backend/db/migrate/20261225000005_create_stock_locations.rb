class CreateStockLocations < ActiveRecord::Migration[8.1]
  def change
    create_table :stock_locations do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :location_type_code_id, null: false
      t.string :name, limit: 50, null: false
      t.boolean :is_main_stock, null: false, default: false
      t.integer :sort_order, null: false, default: 0
      t.boolean :active, null: false, default: true
      t.timestamps

      t.index [ :store_id, :name ], unique: true
      t.index [ :store_id, :id ], unique: true
    end

    # 店舗境界: 別の店舗の選択肢を種類にすると DB が拒否する
    add_foreign_key :stock_locations, :code_values, column: [ :store_id, :location_type_code_id ],
                                                    primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
