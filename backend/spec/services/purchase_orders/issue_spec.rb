require "rails_helper"

RSpec.describe PurchaseOrders::Issue do
  let(:supplier_item) { create(:supplier_item, unit_price: 1280, units_per_purchase: 12) }
  let(:store) { supplier_item.store }
  let(:staff) { create(:staff, store:) }
  let(:placement) { create(:stock_location_item, store:, item: supplier_item.item) }

  it "発行済みの発注書・控えつきの明細・振り分け予定を作る。土曜の夜の発注は月曜に届く" do
    lines = [ { supplier_item_id: supplier_item.id, quantity: 2,
                allocations: [ { stock_location_item_id: placement.id, planned_quantity: 24 } ] } ]
    order = described_class.call(store:, staff:, lines:, now: Time.zone.parse("2026-12-20 01:00")).sole.reload

    expect(order).to have_attributes(status: "issued", supplier: supplier_item.supplier, issued_by: staff,
                                     business_date: Date.new(2026, 12, 19), delivery_date: Date.new(2026, 12, 21))
    expect(order.lines.sole).to have_attributes(quantity: 2, unit_price_snapshot: 1280, units_per_purchase_snapshot: 12,
                                                item_name_snapshot: "生ビール樽", purchase_unit_name_snapshot: "本")
    expect(order.allocations.sole).to have_attributes(stock_location_item: placement, planned_quantity: 24, from_unchecked: true)
  end
end
