require "rails_helper"

RSpec.describe "/api/v1/stock_location_items", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }
  let(:record) { create(:stock_location_item, store:) }

  it_behaves_like "マスタの API" do
    let(:path) { "/api/v1/stock_location_items" }
    let(:other) { create(:stock_location_item) }
    let(:attributes) { { item_id: record.item_id, stock_location_id: create(:stock_location, store:).id, par_quantity: "10" } }
  end

  it "商品で絞れる。別の店舗の商品を指定しても空" do
    create(:stock_location_item, store:)
    sign_in(manager)
    { record.item_id => [ record.id ], create(:stock_location_item).item_id => [] }.each do |item_id, ids|
      get "/api/v1/stock_location_items", params: { item_id: }
      expect(response.parsed_body["stock_location_items"].pluck("id")).to eq ids
    end
  end

  it "定数は変えられるが、商品と場所の組は変わらない" do
    patch "/api/v1/stock_location_items/#{record.id}",
          params: { par_quantity: "2.5", item_id: create(:item, store:).id, lock_version: 0 }, headers: sign_in(manager), as: :json

    expect(response.parsed_body["stock_location_item"]).to include("par_quantity" => "2.5", "item_id" => record.item_id)
  end
end
