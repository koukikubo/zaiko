# 同じ仕入先へ、同じ業務日付に2枚目以降の発注書を出せるようにする。何枚目かを持ち、同じ番号は作れない
class AllowAdditionalPurchaseOrders < ActiveRecord::Migration[8.1]
  OLD = "index_purchase_orders_on_one_per_day"

  def up
    add_column :purchase_orders, :sequence, :integer, null: false, default: 1
    # 取り消して出し直した発注書がすでにあれば、作った順に番号を振る
    execute <<~SQL.squish
      UPDATE purchase_orders SET sequence = numbered.position
      FROM (SELECT id, ROW_NUMBER() OVER (PARTITION BY supplier_id, business_date ORDER BY id) AS position
            FROM purchase_orders) numbered
      WHERE numbered.id = purchase_orders.id
    SQL
    remove_index :purchase_orders, name: OLD
    add_index :purchase_orders, [ :supplier_id, :business_date, :sequence ], unique: true
    add_check_constraint :purchase_orders, "sequence > 0", name: "purchase_orders_sequence_positive"
  end

  def down
    add_index :purchase_orders, [ :supplier_id, :business_date ], unique: true, where: "status <> 'cancelled'", name: OLD
    remove_column :purchase_orders, :sequence
  end
end
