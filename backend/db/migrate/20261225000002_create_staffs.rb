class CreateStaffs < ActiveRecord::Migration[8.1]
  def change
    create_table :staffs do |t|
      # 店舗の索引は下の複合一意インデックスが兼ねるので作らない
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.string :name, limit: 50, null: false
      t.string :name_kana, limit: 100, null: false
      t.string :role, limit: 20, null: false, default: "staff"
      t.string :password_digest, null: false
      t.boolean :active, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      # 子の表が (store_id, staff_id) の複合外部キーで参照するための一意インデックス
      t.index [ :store_id, :id ], unique: true
      t.index [ :store_id, :name ], unique: true
      t.check_constraint "role IN ('manager', 'staff')", name: "staffs_role_values"
    end
  end
end
