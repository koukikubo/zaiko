class CreatePurchaseOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :purchase_orders do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :supplier_id, null: false
      t.date :business_date, null: false
      t.date :delivery_date, null: false
      t.string :status, limit: 20, null: false, default: "draft"
      t.bigint :issued_by_staff_id
      t.datetime :issued_at
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :store_id, :id ], unique: true
      t.index [ :store_id, :delivery_date, :status ] # 朝の「届く予定」と、仕分けが済んでいない発注書の確認
      t.check_constraint "status IN ('draft', 'issued', 'received', 'cancelled')", name: "purchase_orders_status_values"
      t.check_constraint "delivery_date > business_date", name: "purchase_orders_delivery_after_business_date"
    end

    { suppliers: :supplier_id, staffs: :issued_by_staff_id }.each do |table, column|
      add_foreign_key :purchase_orders, table, column: [ :store_id, column ],
                                               primary_key: [ :store_id, :id ], on_delete: :restrict
    end
  end
end
