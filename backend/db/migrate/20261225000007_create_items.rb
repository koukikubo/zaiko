class CreateItems < ActiveRecord::Migration[8.1]
  def change
    create_table :items do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :item_category_id, null: false
      t.bigint :base_unit_code_id, null: false
      t.string :code, limit: 10, null: false
      t.string :name, limit: 100, null: false
      t.string :name_kana, limit: 200, null: false
      t.boolean :key_item, null: false, default: false
      t.boolean :active, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :store_id, :code ], unique: true
      t.index [ :store_id, :id ], unique: true
      t.index [ :store_id, :name_kana ] # 候補検索（よみがなの前方一致）
      t.check_constraint "code ~ '^[0-9]{5}$' AND code <> '00000'", name: "items_code_format"
    end

    # 店舗境界: 別の店舗のカテゴリ・選択肢を指すと DB が拒否する
    add_foreign_key :items, :item_categories, column: [ :store_id, :item_category_id ],
                                              primary_key: [ :store_id, :id ], on_delete: :restrict
    add_foreign_key :items, :code_values, column: [ :store_id, :base_unit_code_id ],
                                          primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
