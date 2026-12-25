require "rails_helper"

RSpec.describe Receipts::Start do
  let(:order) { create(:purchase_order, :issued) }
  let(:line) { create(:purchase_order_line, store: order.store, purchase_order: order) }
  let(:now) { Time.zone.parse("2026-12-16 07:00") }

  before { create_list(:purchase_order_allocation, 2, store: order.store, purchase_order_line: line, planned_quantity: 12) }

  def start(now: self.now) = described_class.call(purchase_order: order, idempotency_key: SecureRandom.uuid, now:)

  it "振り分け予定を写した検品の下書きを作る（入れた数 ＝ 予定数）" do
    line.supplier_item.tap { it.change_unit_price(1280, staff: order.issued_by) }.save!
    receipt = start

    expect(receipt.reload).to have_attributes(status: "sorting", purchase_order: order, supplier: order.supplier,
                                              business_date: Date.new(2026, 12, 16))
    expect(receipt.lines.map(&:purchase_order_allocation)).to match_array order.allocations
    expect(receipt.lines).to all(have_attributes(planned_quantity: 12, received_quantity: 12, unit_price: 1280))
  end

  it "もう一度開くと、同じ検品を返し、直した数を消さない" do
    receipt = start
    receipt.lines.first.update_columns(planned_quantity: 5, received_quantity: 5)

    expect(start(now: now + 1.day)).to eq receipt
    expect(ReceiptLine.pluck(:received_quantity)).to contain_exactly(5, 12)
  end

  it "発行済みでない発注書は断り、何も作らない" do
    order.update!(status: "cancelled")

    expect { start }.to raise_error(ServiceError::Conflict)
    expect(Receipt.count).to eq 0
  end

  it "明細の途中で失敗したら、検品も残さない" do
    allow_any_instance_of(ReceiptLine).to receive(:save!).and_raise(ActiveRecord::StatementInvalid)

    expect { start }.to raise_error(ActiveRecord::StatementInvalid)
    expect(Receipt.count).to eq 0
  end
end
