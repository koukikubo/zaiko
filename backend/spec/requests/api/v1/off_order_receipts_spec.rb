require "rails_helper"

RSpec.describe "/api/v1/receipts（発注外の納品）", type: :request do
  let(:supplier_item) { create(:supplier_item) }
  let(:store) { supplier_item.store }
  let(:placements) { Array.new(2) { create(:stock_location_item, store:, item: supplier_item.item) } }
  let(:headers) { sign_in(create(:staff, store:)) }

  def receipt = response.parsed_body["receipt"]
  def send_json(path, params) = post("/api/v1/receipts#{path}", params:, headers:, as: :json)
  def line(placement, received_quantity) = { supplier_item_id: supplier_item.id, stock_location_item_id: placement.id, received_quantity: }

  def create_receipt(*lines, supplier_id: supplier_item.supplier_id)
    send_json("/off_order", supplier_id:, idempotency_key: "6f9d3c1e-0d5b-4a53-9a53-2f1d2f6b7c11", lines:)
  end

  it "作る → 明細を入れ替える → 仕分完了。古い画面からの入れ替えは 409" do
    2.times { create_receipt(line(placements.first, "3")) }
    expect([ response.status, Receipt.count ]).to eq [ 201, 1 ]
    expect(receipt).to include("purchase_order_id" => nil, "status" => "sorting")
    path, old_version = "/#{receipt["id"]}", receipt["lock_version"]

    2.times { send_json("#{path}/replace_lines", lines: placements.map { line(it, "2.5") }, lock_version: old_version) }
    expect([ response.status, error_code ]).to eq [ 409, "stale_object" ]
    get "/api/v1/receipts#{path}"
    expect(receipt["lines"].pluck("received_quantity")).to eq %w[2.5 2.5]

    send_json("#{path}/complete", lock_version: receipt["lock_version"])
    expect(InventoryLedgerEntry.pluck(:entry_type, :quantity)).to eq [ [ "receive", 2.5 ] ] * 2
    send_json("#{path}/replace_lines", lines: [ line(placements.first, "1") ], lock_version: receipt["lock_version"])
    expect([ response.status, error_code ]).to eq [ 409, "conflict" ]
  end

  it "別の店舗の仕入先は 404。発注書のある検品の明細は入れ替えられない" do
    create_receipt(line(placements.first, "3"), supplier_id: create(:supplier).id)
    expect(response.status).to eq 404

    ordered = create(:receipt, store:)
    send_json("/#{ordered.id}/replace_lines", lines: [ line(placements.first, "1") ], lock_version: ordered.lock_version)
    expect(response.status).to eq 409
  end
end
