require "rails_helper"

RSpec.describe PurchaseOrderProposal do
  let(:placement) { create(:stock_location_item, par_quantity: 10) }
  let(:store) { placement.store }
  let(:today) { Date.new(2026, 12, 15) }

  def count(counted_quantity, status: "confirmed")
    inventory_count = create(:inventory_count, store:, stock_location: placement.stock_location, business_date: today,
                                               status:, confirmed_at: (Time.current if status == "confirmed"))
    create(:inventory_count_line, store:, inventory_count:, stock_location_item: placement, counted_quantity:)
  end

  def proposal = described_class.call(store:, business_date: today)

  it "数えた残りと定数から、通常の仕入先への発注数と振り分け予定の案を作る" do
    supplier_item = create(:supplier_item, store:, item: placement.item, is_primary: true, units_per_purchase: 4)
    count(4)

    expect(proposal).to have_attributes(items_without_supplier: [], lines: [ have_attributes(
      supplier_item:, quantity: 2, allocations: [ have_attributes(key: placement, planned: 8, from_unchecked: false) ]
    ) ])
  end

  it "確定していない在庫チェックは、数えていないものとして扱う" do
    create(:supplier_item, store:, item: placement.item, is_primary: true)
    count(4, status: "draft")

    expect(proposal.lines.sole).to have_attributes(quantity: 10, allocations: [ have_attributes(from_unchecked: true) ])
  end

  it "不足しているのに通常の仕入先がない商品は、分けて返す" do
    create(:supplier_item, store:, item: placement.item)

    expect(proposal).to have_attributes(lines: [], items_without_supplier: [ placement.item ])
  end

  it "足りている商品・無効な商品・別の店舗の商品は出さない" do
    count(10)
    create(:stock_location_item, store:, par_quantity: 5, item: create(:item, store:, active: false))
    create(:stock_location_item, par_quantity: 5)

    expect(proposal).to have_attributes(lines: [], items_without_supplier: [])
  end
end
