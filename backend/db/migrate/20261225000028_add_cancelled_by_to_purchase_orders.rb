# 発注書を取り消した人と日時を残す。これより前に取り消したものは、どちらも空のまま
class AddCancelledByToPurchaseOrders < ActiveRecord::Migration[8.1]
  def change
    add_column :purchase_orders, :cancelled_by_staff_id, :bigint
    add_column :purchase_orders, :cancelled_at, :datetime
    add_foreign_key :purchase_orders, :staffs, column: [ :store_id, :cancelled_by_staff_id ],
                                               primary_key: [ :store_id, :id ], on_delete: :restrict
    add_check_constraint :purchase_orders, "(cancelled_by_staff_id IS NULL) = (cancelled_at IS NULL)",
                         name: "purchase_orders_cancelled_by_and_at_together"
  end
end
