class ForbidAllClosedWdaysOnStores < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :stores, "NOT (closed_wdays @> ARRAY[0,1,2,3,4,5,6])", name: "stores_closed_wdays_not_all"
  end
end
