class CreateSuppliers < ActiveRecord::Migration[8.1]
  def change
    create_table :suppliers do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.string :name, limit: 100, null: false
      t.string :name_kana, limit: 200, null: false
      t.string :addressee, limit: 100, null: false
      t.bigint :order_method_code_id
      t.string :fax_number, limit: 20
      t.string :phone_number, limit: 20
      t.boolean :active, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :store_id, :name ], unique: true
      t.index [ :store_id, :id ], unique: true
    end

    # 店舗境界: 別の店舗の選択肢を発注方法にすると DB が拒否する（発注方法が空なら確かめない）
    add_foreign_key :suppliers, :code_values, column: [ :store_id, :order_method_code_id ],
                                              primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
