class CreateReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :receipts do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :purchase_order_id # 発注外の納品（FR-07）は NULL
      t.bigint :supplier_id, null: false
      t.date :business_date, null: false
      t.string :status, limit: 20, null: false, default: "sorting"
      t.uuid :idempotency_key, null: false
      t.bigint :completed_by_staff_id
      t.datetime :completed_at
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index :idempotency_key, unique: true
      t.index :purchase_order_id, unique: true, where: "purchase_order_id IS NOT NULL"
      t.index [ :store_id, :id ], unique: true
      t.index [ :store_id, :business_date, :status ] # 夜の在庫チェックの前に、未完了の仕分けを調べる
      t.check_constraint "status IN ('sorting', 'completed')", name: "receipts_status_values"
      t.check_constraint "(status = 'completed') = (completed_at IS NOT NULL)", name: "receipts_completed_at_pair"
    end

    { purchase_orders: :purchase_order_id, suppliers: :supplier_id, staffs: :completed_by_staff_id }
      .each do |table, column|
        add_foreign_key :receipts, table, column: [ :store_id, column ],
                                          primary_key: [ :store_id, :id ], on_delete: :restrict
      end
  end
end
