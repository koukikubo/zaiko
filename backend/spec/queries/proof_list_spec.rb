require "rails_helper"

RSpec.describe ProofList do
  let(:manager) { create(:staff, role: :manager, name: "浅井") }
  let(:store) { manager.store }
  let(:date) { Date.new(2026, 12, 15) }

  def rows(*columns, basis: "business_date", from: date, to: date)
    described_class.new(store:, basis:, from:, to:).rows.map { it.to_h.values_at(*columns) }
  end

  def reason(code) = create(:code_value, code_type: create(:code_type, store:, code:))

  it "発注と取り消し・ロスと訂正を、前後の数と操作した人つきで並べる" do
    Current.set(staff: manager) do
      line = create(:purchase_order_line, store:, quantity: 2, purchase_order: create(:purchase_order, store:, business_date: date))
      line.purchase_order.update!(status: "issued", issued_by: manager, issued_at: Time.current)
      line.purchase_order.update!(status: "cancelled")
      entry = create(:inventory_ledger_entry, store:, entry_type: "loss", quantity: -3, business_date: date, reason_code: reason("LOSS_REASON"))
      InventoryLedgerEntries::Correct.call(entry:, correct_quantity: -2, reason_code: reason("CORRECTION_REASON"), staff: manager,
                                           now: Time.zone.parse("2026-12-15 20:00"))
    end

    expect(rows(:slip, :operation, :before, :after, :staff)).to eq [
      [ "発注書", "発注", nil, 2, "浅井" ], [ "発注書", "取り消し", 2, 0, "浅井" ],
      [ "ロス", "登録", nil, -3, "浅井" ], [ "訂正", "訂正", -3, -2, "浅井" ]
    ]
  end
end
