require "rails_helper"

RSpec.describe "保管場所と商品カテゴリの API", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }

  describe "/api/v1/stock_locations" do
    it_behaves_like "マスタの API" do
      let(:path) { "/api/v1/stock_locations" }
      let(:record) { create(:stock_location, store:) }
      let(:other) { create(:stock_location) }
      let(:attributes) { { name: "屋外の冷凍庫", location_type_code_id: record.location_type_code_id, is_main_stock: true } }
    end

    it "保管場所の種類ではない選択肢は 422、別の店舗の選択肢は 404" do
      [ create(:code_value, code_type: create(:code_type, store:)), create(:stock_location).location_type ]
        .zip([ 422, 404 ]) do |type, status|
        post "/api/v1/stock_locations", params: { name: "棚", location_type_code_id: type.id },
                                        headers: sign_in(manager), as: :json
        expect(response.status).to eq status
      end
    end
  end

  describe "/api/v1/item_categories" do
    it_behaves_like "マスタの API" do
      let(:path) { "/api/v1/item_categories" }
      let(:record) { create(:item_category, store:) }
      let(:other) { create(:item_category) }
      let(:attributes) { { name: "飲料" } }
    end

    it "階層は親から決まり、送られた値は使わない" do
      parent = create(:item_category, store:)
      post "/api/v1/item_categories", params: { name: "ビール", parent_id: parent.id, depth: 3 },
                                      headers: sign_in(manager), as: :json

      expect(response.parsed_body["item_category"]).to include("depth" => 2, "parent_id" => parent.id)
    end
  end
end
