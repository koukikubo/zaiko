require "rails_helper"

RSpec.describe Receipts::Complete do
  let(:line) { create(:receipt_line, unit_price: 500) } # 24本入れた
  let(:receipt) { line.receipt }
  let(:staff) { create(:staff, store: receipt.store) }
  let(:now) { Time.zone.parse("2026-12-17 07:00") }

  before { receipt.purchase_order.update!(status: "issued", issued_by: staff, issued_at: now - 1.day) }
  def complete(staff: self.staff) = described_class.call(receipt: Receipt.find(receipt.id), staff:, now:)

  it "明細ごとに台帳へ仕入を1行書き、検品を完了、発注書を受け取り済みにする" do
    line.supplier_item.tap { it.change_unit_price(1280, staff:) }.update!(units_per_purchase: 12)
    completed = complete

    expect(completed.reload).to have_attributes(status: "completed", completed_by: staff, completed_at: now)
    expect(receipt.purchase_order.reload.status).to eq "received"
    expect(InventoryLedgerEntry.sole).to have_attributes(
      entry_type: "receive", quantity: 24, unit_cost: "106.6667".to_d, receipt_line: line, recorded_by: staff,
      item: line.supplier_item.item, stock_location: line.stock_location, business_date: Date.new(2026, 12, 17)
    )
    expect(line.reload.unit_price).to eq 1280 # マスタ優先
  end

  it "マスタの単価が 0 なら、手入力の単価を使い、マスタを最新にする" do
    complete

    expect(InventoryLedgerEntry.sole.unit_cost).to eq 500
    expect(line.supplier_item.reload).to have_attributes(unit_price: 500, price_updated_by: staff)
  end

  it "全く届かなかった発注も 0 で完了でき、台帳には書かない" do
    diff = create(:code_type, store: receipt.store, code: CodeType::RECEIPT_DIFF)
    line.update!(received_quantity: 0, diff_code: create(:code_value, code_type: diff))
    expect(complete.status).to eq "completed"
    expect(InventoryLedgerEntry.count).to eq 0
  end

  it "二度押ししても台帳は1回分で、2回目も完了した検品を返す（完了した人と日時は変わらない）" do
    complete

    expect(complete(staff: create(:staff, store: receipt.store))).to have_attributes(status: "completed", completed_by: staff)
    expect(InventoryLedgerEntry.count).to eq 1
  end
end
