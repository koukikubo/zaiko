class CreateItemCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :item_categories do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :parent_id
      t.integer :depth, limit: 2, null: false
      t.string :name, limit: 50, null: false
      t.integer :sort_order, null: false, default: 0
      t.boolean :active, null: false, default: true
      t.timestamps

      # 大分類（親が NULL）どうしも同じ名前を作らないよう、NULL を同じ値として比べる
      t.index [ :store_id, :parent_id, :name ], unique: true, nulls_not_distinct: true
      t.index [ :store_id, :id ], unique: true
      t.check_constraint "depth BETWEEN 1 AND 3", name: "item_categories_depth_range"
      t.check_constraint "(depth = 1) = (parent_id IS NULL)", name: "item_categories_root_has_no_parent"
    end

    add_foreign_key :item_categories, :item_categories, column: [ :store_id, :parent_id ],
                                                        primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
