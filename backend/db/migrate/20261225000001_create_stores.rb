class CreateStores < ActiveRecord::Migration[8.1]
  def change
    create_table :stores do |t|
      t.string :code, limit: 30, null: false, index: { unique: true }
      t.string :name, limit: 150, null: false
      t.string :time_zone, limit: 50, null: false, default: "Asia/Tokyo"
      t.time :business_day_start, null: false, default: "04:00"
      t.integer :closed_wdays, array: true, null: false, default: [ 0 ]
      t.boolean :decimal_enabled, null: false, default: true
      t.integer :decimal_places, limit: 2, null: false, default: 2
      t.boolean :active, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.check_constraint "closed_wdays <@ ARRAY[0,1,2,3,4,5,6]", name: "stores_closed_wdays_range"
      t.check_constraint "decimal_places BETWEEN 0 AND 3", name: "stores_decimal_places_range"
    end
  end
end
