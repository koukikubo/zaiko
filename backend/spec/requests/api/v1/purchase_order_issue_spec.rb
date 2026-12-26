require "rails_helper"

RSpec.describe "POST /api/v1/purchase_orders", type: :request do
  let(:supplier_item) { create(:supplier_item, unit_price: 1280, units_per_purchase: 12) }
  let(:store) { supplier_item.store }
  let(:placement) { create(:stock_location_item, store:, item: supplier_item.item) }
  let(:headers) { sign_in(create(:staff, store:)) }

  def send_json(path, params = {}) = post("/api/v1/purchase_orders#{path}", params:, headers:, as: :json)

  def issue(quantity: "2", planned: "24", known_order_ids: [], **line)
    allocations = [ { stock_location_item_id: placement.id, planned_quantity: planned } ]
    send_json("", business_date: "2020-01-01", known_order_ids:, lines: [ { supplier_item_id: supplier_item.id, quantity:, allocations:, **line } ])
  end

  it "保存すると発行済みの発注書になる。送られた業務日付と、マスタにある単価は使わない" do
    issue(unit_price: "1")
    expect(response.status).to eq 201
    order = response.parsed_body["purchase_orders"].sole
    expect(order).to include("status" => "issued", "business_date" => BusinessDate.at(Time.current, store:).iso8601)

    get "/api/v1/purchase_orders/#{order["id"]}"
    line = response.parsed_body.dig("purchase_order", "lines").sole
    expect(line).to include("quantity" => "2.0", "unit_price" => "1280.0")
    expect(line["allocations"].sole).to include("planned_quantity" => "24.0")
  end

  it "同じ仕入先へ2枚目は 409。取り消せば出し直せる" do
    2.times { issue }
    expect([ response.status, PurchaseOrder.count ]).to eq [ 409, 1 ]

    send_json("/#{PurchaseOrder.sole.id}/cancel")
    expect(response.parsed_body.dig("purchase_order", "status")).to eq "cancelled"
    issue
    expect(response.status).to eq 201
    get "/api/v1/purchase_orders?status=issued"
    expect(response.parsed_body["purchase_orders"].size).to eq 1
  end

  it "今夜の発注書を知ったうえでの追加は、2枚目として保存する" do
    issue
    issue(known_order_ids: [ PurchaseOrder.sole.id ])

    expect(response.status).to eq 201
    expect(response.parsed_body["purchase_orders"].sole).to include("sequence" => 2, "status" => "issued")
  end

  it "まちがった明細は、何も保存しない" do
    other = create(:supplier_item)
    { { planned: "23" } => 422, { quantity: "0", planned: "0" } => 422, { quantity: "x" } => 422, { allocations: nil } => 422,
      { supplier_item_id: other.id } => 404, { supplier_item_id: nil } => 404 }.each do |bad, status|
      issue(**bad)
      expect([ bad, response.status ]).to eq [ bad, status ]
    end
    send_json("", lines: [])
    expect([ response.status, PurchaseOrder.count ]).to eq [ 400, 0 ]
  end
end
