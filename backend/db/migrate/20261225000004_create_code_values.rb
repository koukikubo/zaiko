class CreateCodeValues < ActiveRecord::Migration[8.1]
  def change
    create_table :code_values do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :code_type_id, null: false
      t.bigint :parent_id
      t.string :code, limit: 5, null: false
      t.string :name, limit: 50, null: false
      t.string :note, limit: 100
      t.integer :decimal_places, limit: 2
      t.integer :sort_order, null: false, default: 0
      t.string :system_key, limit: 30
      t.boolean :system_reserved, null: false, default: false
      t.boolean :active, null: false, default: true
      t.timestamps

      t.index [ :code_type_id, :code ], unique: true
      t.index [ :code_type_id, :system_key ], unique: true, where: "system_key IS NOT NULL"
      t.index [ :store_id, :id ], unique: true
      t.index [ :store_id, :parent_id ]
      t.check_constraint "code ~ '^[0-9]{5}$' AND code <> '00000'", name: "code_values_code_format"
      t.check_constraint "decimal_places BETWEEN 0 AND 3", name: "code_values_decimal_places_range"
    end

    # 店舗境界: 別の店舗の基本コード・選択肢を指すと DB が拒否する
    add_foreign_key :code_values, :code_types, column: [ :store_id, :code_type_id ],
                                               primary_key: [ :store_id, :id ], on_delete: :restrict
    add_foreign_key :code_values, :code_values, column: [ :store_id, :parent_id ],
                                                primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
