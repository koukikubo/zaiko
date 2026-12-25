require "rails_helper"

RSpec.describe InventoryCounts::Start do
  let(:placement) { create(:stock_location_item) }
  let(:store) { placement.store }
  let(:staff) { create(:staff, store:) }
  let(:now) { Time.zone.parse("2026-12-17 01:00") } # 業務日付は 12/16

  def start(staff: self.staff) = described_class.call(stock_location: placement.stock_location, staff:, now:)

  it "その場所の有効な商品を並べ、帳簿の数を入れ、残りは空にする" do
    create(:stock_location_item, store:, stock_location: placement.stock_location, active: false)
    create(:inventory_ledger_entry, store:, item: placement.item, stock_location: placement.stock_location, quantity: 10)
    count = start

    expect(count).to have_attributes(status: "draft", business_date: Date.new(2026, 12, 16), recorded_by: staff)
    expect(count.lines.sole).to have_attributes(stock_location_item: placement, book_quantity: 10, counted_quantity: nil)
  end

  it "もう一度開くと、同じ在庫チェックを返し、入力の途中を消さない" do
    count = start
    count.lines.sole.update!(counted_quantity: 3)

    expect(start).to eq count
    expect(count.lines.sole.reload.counted_quantity).to eq 3
  end

  it "仕分けが済んでいない発注書があれば始めず、残っているものを返す" do
    order = create(:purchase_order, :issued, store:) # 届く日は 12/16

    expect { start }.to raise_error(ServiceError::PreconditionFailed) { expect(it.details.purchase_orders).to eq [ order ] }
    expect(InventoryCount.count).to eq 0
  end

  it "別の店舗のスタッフは断る" do
    expect { start(staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)
  end
end
