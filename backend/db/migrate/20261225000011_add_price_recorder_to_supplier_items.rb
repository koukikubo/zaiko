class AddPriceRecorderToSupplierItems < ActiveRecord::Migration[8.1]
  def change
    add_column :supplier_items, :price_updated_by_staff_id, :bigint
    add_column :supplier_items, :price_updated_at, :datetime

    add_check_constraint :supplier_items, "(price_updated_by_staff_id IS NULL) = (price_updated_at IS NULL)",
                         name: "supplier_items_price_recorder_pair"
    # 店舗境界: 別の店舗のスタッフを指すと DB が拒否する
    add_foreign_key :supplier_items, :staffs, column: [ :store_id, :price_updated_by_staff_id ],
                                              primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
