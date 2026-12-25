class CreateInventoryCounts < ActiveRecord::Migration[8.1]
  def change
    create_table :inventory_counts do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :stock_location_id, null: false
      t.date :business_date, null: false
      t.string :status, limit: 20, null: false, default: "draft"
      t.bigint :recorded_by_staff_id, null: false
      t.datetime :confirmed_at
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :stock_location_id, :business_date ], unique: true
      t.index [ :store_id, :id ], unique: true
      t.check_constraint "status IN ('draft', 'confirmed')", name: "inventory_counts_status_values"
      t.check_constraint "(status = 'confirmed') = (confirmed_at IS NOT NULL)", name: "inventory_counts_confirmed_at_pair"
    end

    { stock_locations: :stock_location_id, staffs: :recorded_by_staff_id }.each do |table, column|
      add_foreign_key :inventory_counts, table, column: [ :store_id, column ],
                                                primary_key: [ :store_id, :id ], on_delete: :restrict
    end
  end
end
