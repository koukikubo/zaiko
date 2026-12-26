require "rails_helper"

RSpec.describe "/api/v1/receipts", type: :request do
  let(:allocation) { create(:purchase_order_allocation) }
  let(:order) { allocation.purchase_order_line.purchase_order }
  let(:staff) { create(:staff, store: order.store) }
  let(:headers) { sign_in(staff) }

  before { order.update!(status: "issued", issued_by: staff, issued_at: Time.current) }

  def receipt = response.parsed_body["receipt"]
  def send_json(method, path, params) = public_send(method, "/api/v1/receipts#{path}", params:, headers:, as: :json)

  it "開く → 直す → 仕分完了。完了を二度押ししても、仕入の記録は1回分" do
    send_json(:post, "", purchase_order_id: order.id)
    line, path = receipt["lines"].sole, "/#{receipt["id"]}"
    expect(line).to include("planned_quantity" => "24.0", "received_quantity" => "24.0", "unit" => "本")

    diff = create(:code_value, code_type: create(:code_type, store: order.store, code: CodeType::RECEIPT_DIFF))
    changes = { id: line["id"], received_quantity: "20", diff_code_id: diff.id }
    send_json(:patch, path, lines: [ changes ], lock_version: receipt["lock_version"])
    expect(receipt["lines"].sole).to include("received_quantity" => "20.0", "diff_code_id" => diff.id)

    version = receipt["lock_version"]
    2.times { send_json(:post, "#{path}/complete", lock_version: version) }
    expect([ response.status, receipt["status"], InventoryLedgerEntry.sole.quantity ]).to eq [ 200, "completed", 20 ]
  end

  it "不足は本在庫から先に減らした案を返し、保存はしない。予定より多い数・数でない値は 422" do
    supplier_item = allocation.purchase_order_line.supplier_item
    main = create(:stock_location, store: order.store, is_main_stock: true)
    create(:purchase_order_allocation, store: order.store, purchase_order_line: allocation.purchase_order_line,
           stock_location_item: create(:stock_location_item, store: order.store, item: supplier_item.item, stock_location: main))
    send_json(:post, "", purchase_order_id: order.id)
    first, second = receipt["lines"].pluck("id")
    path = "/api/v1/receipts/#{receipt["id"]}/shortage"

    get path, params: { supplier_item_id: supplier_item.id, received_quantity: "30" }
    expect(response.parsed_body["lines"])
      .to eq [ { "id" => first, "received_quantity" => "24.0" }, { "id" => second, "received_quantity" => "6.0" } ]
    expect(ReceiptLine.pluck(:received_quantity)).to eq [ 24, 24 ]

    supplier_item.item.base_unit.update!(decimal_places: 0)
    %w[49 -1 x NaN 30.5].each do |received_quantity|
      get path, params: { supplier_item_id: supplier_item.id, received_quantity: }
      expect(response.status).to eq 422
    end
  end

  it "仕分けが済んでいない納品を知らせる" do
    headers
    get "/api/v1/receipts/pending"
    expect(response.parsed_body["pending"].sole).to include("type" => "purchase_order", "id" => order.id)
  end

  it "別の店舗の発注書・検品は 404" do
    other = create(:receipt)
    send_json(:post, "", purchase_order_id: other.purchase_order_id)
    expect(response.status).to eq 404
    send_json(:post, "/#{other.id}/complete", lock_version: 0)
    expect([ response.status, other.reload.status ]).to eq [ 404, "sorting" ]
  end
end
