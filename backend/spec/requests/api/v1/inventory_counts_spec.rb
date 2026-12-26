require "rails_helper"

RSpec.describe "/api/v1/inventory_counts", type: :request do
  let(:placement) { create(:stock_location_item) }
  let(:headers) { sign_in(create(:staff, store: placement.store)) }

  def count = response.parsed_body["inventory_count"]
  def send_json(method, path, params) = public_send(method, "/api/v1/inventory_counts#{path}", params:, headers:, as: :json)

  it "始めると帳簿の数つきの明細を返す。もう一度始めても、同じものを返す" do
    2.times { send_json(:post, "", stock_location_id: placement.stock_location_id) }
    expect(count["lines"].sole).to include("book_quantity" => "0.0", "counted_quantity" => nil, "unit" => "本")
    id = count["id"]

    get "/api/v1/inventory_counts"
    expect(response.parsed_body["inventory_counts"].sole).to include("id" => id, "status" => "draft")
  end

  it "別の店舗の保管場所・在庫チェックは 404" do
    other = create(:inventory_count)
    send_json(:post, "", stock_location_id: other.stock_location_id)
    expect(response.status).to eq 404
    get "/api/v1/inventory_counts/#{other.id}"
    expect(response.status).to eq 404
  end

  it "始める → 途中保存 → 確定。確定を二度押ししても同じ結果を返す" do
    send_json(:post, "", stock_location_id: placement.stock_location_id)
    expect(count["lines"].sole).to include("book_quantity" => "0.0", "counted_quantity" => nil, "unit" => "本")

    id, line = count["id"], count["lines"].sole
    send_json(:patch, "/#{id}", lines: [ { id: line["id"], counted_quantity: "3" } ], lock_version: count["lock_version"])
    expect(count["lines"].sole).to include("counted_quantity" => "3.0")

    version = count["lock_version"]
    2.times { send_json(:post, "/#{id}/confirm", lock_version: version) }
    expect([ response.status, count["status"], InventoryLedgerEntry.sole.quantity ]).to eq [ 200, "confirmed", 3 ]
  end

  it "版がなければ 422、明細がなければ 400、別の店舗のものは 404" do
    other = create(:inventory_count)
    send_json(:post, "", stock_location_id: placement.stock_location_id)
    id = count["id"]
    lines = [ { id: 0, counted_quantity: "3" } ]
    { "/#{id}" => { lines: }, "/#{other.id}" => { lines:, lock_version: 0 } }.zip([ 422, 404 ]) do |(path, params), status|
      send_json(:patch, path, params)
      expect(response.status).to eq status
    end
    send_json(:patch, "/#{id}", lock_version: 0)
    expect(response.status).to eq 400
    send_json(:post, "", stock_location_id: other.stock_location_id)
    expect(response.status).to eq 404
  end

  it "仕分けが済んでいない納品があれば 422 で、残っているものを返す" do
    order = create(:purchase_order, :issued, store: placement.store, business_date: 2.days.ago.to_date)
    send_json(:post, "", stock_location_id: placement.stock_location_id)

    expect(response.parsed_body["error"]).to include("code" => "precondition_failed", "details" => [
      { "type" => "purchase_order", "id" => order.id, "supplier_name" => order.supplier.name }
    ])
  end
end
