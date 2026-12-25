class CreateCodeTypes < ActiveRecord::Migration[8.1]
  def change
    create_table :code_types do |t|
      # 店舗の索引は下の複合一意インデックスが兼ねるので作らない
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.string :code, limit: 30, null: false
      t.string :name, limit: 50, null: false
      t.string :description, limit: 200
      t.boolean :system_reserved, null: false, default: false
      t.boolean :active, null: false, default: true
      t.timestamps

      t.index [ :store_id, :code ], unique: true
      # 子の表（code_values）が (store_id, code_type_id) の複合外部キーで参照するため
      t.index [ :store_id, :id ], unique: true
      t.check_constraint "code ~ '^[A-Z][A-Z0-9_]*$'", name: "code_types_code_format"
    end
  end
end
