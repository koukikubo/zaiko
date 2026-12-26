require "rails_helper"

RSpec.describe InventoryLedgerEntries::Correct do
  let(:store) { create(:store) }
  let(:staff) { create(:staff, store:, role: "manager") }
  let(:reason_code) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::CORRECTION_REASON)) }
  let(:entry) { create(:inventory_ledger_entry, store:, entry_type: "receive", receipt_line: create(:receipt_line, store:)) }
  let(:now) { Time.zone.parse("2027-01-05 10:00") } # 元の記録は 2026-12-16 の仕入 +10

  def correct(correct_quantity, entry: self.entry, **overrides)
    described_class.call(entry:, correct_quantity:, reason_code:, staff:, now:, **overrides)
  end

  def stock(as_of: nil) = StockQuantities.call(store:, as_of:)[[ entry.item_id, entry.stock_location_id ]]

  it "打ち消す行と正しい行を、訂正した日の日付で足す。元の行と過去の日の数は変わらない" do
    reversal, adjust = correct(8)

    shared = { item: entry.item, stock_location: entry.stock_location, unit_cost: entry.unit_cost, reason_code:,
               recorded_by: staff, receipt_line: entry.receipt_line, business_date: Date.new(2027, 1, 5) }
    expect(reversal).to have_attributes(entry_type: "reversal", quantity: -10, reverses_entry: entry, **shared)
    expect(adjust).to have_attributes(entry_type: "adjust", quantity: 8, operation_id: reversal.operation_id, **shared)
    expect([ stock, stock(as_of: entry.business_date) ]).to eq [ 8, 10 ]
    expect(entry.reload.quantity).to eq 10
  end
end
