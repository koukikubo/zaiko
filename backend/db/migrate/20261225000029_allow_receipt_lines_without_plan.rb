# 発注外の納品（FR-07）の明細には予定がない。予定との差がないので、差異の理由を求めない
class AllowReceiptLinesWithoutPlan < ActiveRecord::Migration[8.1]
  NAME = "receipt_lines_diff_needs_reason"
  OLD = "received_quantity = planned_quantity OR diff_code_id IS NOT NULL"

  def change
    remove_check_constraint :receipt_lines, OLD, name: NAME
    add_check_constraint :receipt_lines, "purchase_order_allocation_id IS NULL OR #{OLD}", name: NAME
    add_check_constraint :receipt_lines, "purchase_order_allocation_id IS NOT NULL OR planned_quantity = 0",
                         name: "receipt_lines_no_plan_without_order"
  end
end
