require "rails_helper"

RSpec.describe ProofList do
  include ActiveSupport::Testing::TimeHelpers

  let(:manager) { create(:staff, role: :manager, name: "浅井") }
  let(:store) { manager.store }
  let(:date) { Date.new(2026, 12, 15) }

  def rows(*columns, basis: "business_date", from: date, to: date, history: true)
    described_class.new(store:, basis:, from:, to:, history:).rows.map { it.to_h.values_at(*columns) }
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
    expect(rows(:slip, :operation, :before, :after, history: false)).to eq [ [ "訂正", "訂正後", nil, -2 ] ]
  end

  it "仕分けと在庫チェックの訂正は、修正履歴なしなら元の行に訂正後の数で出る" do
    order = create(:purchase_order, :issued, store:, business_date: date - 1, delivery_date: date)
    line = create(:purchase_order_line, store:, purchase_order: order)
    create(:purchase_order_allocation, store:, purchase_order_line: line, planned_quantity: 24)
    now = Time.zone.parse("2026-12-15 08:00")
    receipt = Receipts::Start.call(purchase_order: order, idempotency_key: SecureRandom.uuid, now:)
    Receipts::Complete.call(receipt:, staff: manager, now:)
    location = StockLocationItem.sole.stock_location
    count = InventoryCounts::Start.call(stock_location: location, staff: manager, now:)
    count.lines.sole.update!(counted_quantity: 20)
    InventoryCounts::Confirm.call(inventory_count: count.reload, staff: manager, now:)
    { "receive" => 23, "nightly_count" => -5 }.each do |entry_type, correct_quantity|
      InventoryLedgerEntries::Correct.call(entry: InventoryLedgerEntry.find_by!(entry_type:), correct_quantity:, staff: manager, now:,
                                           reason_code: CodeValue.find_by(code_type: CodeType.where(code: "CORRECTION_REASON")) || reason("CORRECTION_REASON"))
    end

    expect(rows(:slip, :before, :after)).to eq [ [ "仕分け", 24, 24 ], [ "在庫チェック", 24, 20 ], [ "訂正", 24, 23 ], [ "訂正", -4, -5 ] ]
    expect(rows(:slip, :before, :after, history: false)).to eq [ [ "仕分け", 24, 23 ], [ "在庫チェック", 24, 19 ] ]
  end

  it "伝票日付と入力日付のどちらでも絞れる。日の区切りは店舗の時刻で見る" do
    travel_to(Time.zone.parse("2026-12-16 01:00")) do # 15日の夜の発注を、日付が変わってから入力した
      create(:purchase_order_line, store:, purchase_order: create(:purchase_order, :issued, store:, business_date: date))
    end

    expect([ date, date + 1 ].map { rows(:slip, from: it, to: it).size }).to eq [ 1, 0 ]
    expect([ date, date + 1 ].map { rows(:slip, from: it, to: it, basis: "entered_on").size }).to eq [ 0, 1 ]
  end
end
