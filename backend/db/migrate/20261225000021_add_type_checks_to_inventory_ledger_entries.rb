class AddTypeChecksToInventoryLedgerEntries < ActiveRecord::Migration[8.1]
  CHECKS = {
    type_values: "entry_type IN ('receive', 'return', 'nightly_count', 'loss', " \
                 "'transfer_out', 'transfer_in', 'adjust', 'reversal')",
    quantity_not_zero: "quantity <> 0",
    receive_needs_receipt_line: "entry_type <> 'receive' OR receipt_line_id IS NOT NULL",
    count_needs_count_line: "entry_type <> 'nightly_count' OR inventory_count_line_id IS NOT NULL",
    needs_reason: "entry_type NOT IN ('loss', 'return', 'adjust', 'reversal') OR reason_code_id IS NOT NULL",
    reversal_pair: "(entry_type = 'reversal') = (reverses_entry_id IS NOT NULL)",
    in_is_positive: "entry_type NOT IN ('receive', 'transfer_in') OR quantity > 0",
    out_is_negative: "entry_type NOT IN ('loss', 'return', 'transfer_out') OR quantity < 0"
  }.freeze

  def change
    CHECKS.each { |name, sql| add_check_constraint :inventory_ledger_entries, sql, name: "ledger_#{name}" }
  end
end
