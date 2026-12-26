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

  describe "同じ夜にすでに発注した分" do
    let(:supplier_item) { create(:supplier_item, store:, item: placement.item, is_primary: true, units_per_purchase: 4) }

    def order(planned, **attributes)
      purchase_order = create(:purchase_order, :issued, store:, supplier: supplier_item.supplier, business_date: today, **attributes)
      line = create(:purchase_order_line, store:, purchase_order:, supplier_item:)
      create(:purchase_order_allocation, store:, purchase_order_line: line, stock_location_item: placement,
                                         planned_quantity: planned)
    end

    it "差し引いて、まだ足りない分だけを出す。すべて発注済みなら出さない" do
      count(2) # 不足は 8
      allocation = order(4)
      expect(proposal.lines.sole).to have_attributes(quantity: 1, allocations: [ have_attributes(planned: 4) ])

      allocation.update!(planned_quantity: 8)
      expect(proposal.lines).to be_empty
    end

    it "下書き・取り消した発注書・前の日の発注書は差し引かない" do
      count(2)
      order(8, status: "cancelled")
      order(8, status: "draft", sequence: 2)
      order(8, business_date: today - 1)

      expect(proposal.lines.sole.quantity).to eq 2
    end
  end

  it "足りている商品・無効な商品・別の店舗の商品は出さない" do
    count(10)
    create(:stock_location_item, store:, par_quantity: 5, item: create(:item, store:, active: false))
    create(:stock_location_item, par_quantity: 5)

    expect(proposal).to have_attributes(lines: [], items_without_supplier: [])
  end
end
