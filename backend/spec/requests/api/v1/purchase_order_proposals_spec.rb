require "rails_helper"

RSpec.describe "GET /api/v1/purchase_order_proposal", type: :request do
  let(:supplier_item) { create(:supplier_item, is_primary: true, units_per_purchase: 12) }
  let(:store) { supplier_item.store }

  before { sign_in(create(:staff, store:)) }

  it "不足から、仕入先ごとの発注数と振り分け予定の案を返す" do
    placement = create(:stock_location_item, store:, item: supplier_item.item, par_quantity: 20)
    get "/api/v1/purchase_order_proposal"

    line = response.parsed_body["lines"].sole
    expect(line).to include("supplier_item_id" => supplier_item.id, "quantity" => "2", "purchase_unit" => "本")
    expect(line["allocations"].sole)
      .to include("stock_location_item_id" => placement.id, "planned_quantity" => "24.0", "from_unchecked" => true)
  end

  it "仕入先が決まっていない商品は、別に知らせる。別の店舗の商品は出ない" do
    placement = create(:stock_location_item, store:, par_quantity: 5)
    create(:stock_location_item, par_quantity: 5)
    get "/api/v1/purchase_order_proposal"

    expect(response.parsed_body).to include("lines" => [], "items_without_supplier" => [ placement.item.slice(:id, :name) ])
  end
end
