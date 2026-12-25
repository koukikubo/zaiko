class CreateInventoryLedgerEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :inventory_ledger_entries do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.date :business_date, null: false
      t.bigint :item_id, null: false
      t.bigint :stock_location_id, null: false
      t.string :entry_type, limit: 20, null: false
      t.decimal :quantity, precision: 12, scale: 3, null: false # 在庫単位。入はプラス、出はマイナス
      t.decimal :unit_cost, precision: 14, scale: 4, null: false # 在庫単位あたり
      t.boolean :estimated, null: false, default: false
      t.uuid :operation_id, null: false
      t.bigint :receipt_line_id
      t.bigint :inventory_count_line_id
      t.bigint :reason_code_id
      t.bigint :reverses_entry_id
      t.bigint :recorded_by_staff_id, null: false
      t.datetime :created_at, null: false # 追記のみなので updated_at は持たない

      t.index [ :store_id, :id ], unique: true
      t.index [ :store_id, :item_id, :stock_location_id, :business_date ], name: "index_ledger_on_stock_and_date"
      t.index [ :store_id, :business_date ]
      t.index :operation_id
      # 同じ元の記録から二重に作らない
      t.index :reverses_entry_id, unique: true, where: "reverses_entry_id IS NOT NULL"
      t.index [ :receipt_line_id, :entry_type ], unique: true, name: "index_ledger_on_receive_once",
              where: "receipt_line_id IS NOT NULL AND entry_type = 'receive'"
      t.index :inventory_count_line_id, unique: true, name: "index_ledger_on_nightly_count_once",
              where: "inventory_count_line_id IS NOT NULL AND entry_type = 'nightly_count'"
    end

    { items: :item_id, stock_locations: :stock_location_id, receipt_lines: :receipt_line_id,
      inventory_count_lines: :inventory_count_line_id, code_values: :reason_code_id,
      inventory_ledger_entries: :reverses_entry_id, staffs: :recorded_by_staff_id }.each do |table, column|
      add_foreign_key :inventory_ledger_entries, table, column: [ :store_id, column ],
                                                        primary_key: [ :store_id, :id ], on_delete: :restrict
    end
  end
end
