require "rails_helper"

RSpec.describe "基本コードマスタの API", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }
  let(:unit) { create(:code_type, store:, code: "UNIT", system_reserved: true) }

  describe "/api/v1/code_types" do
    it_behaves_like "マスタの API" do
      let(:path) { "/api/v1/code_types" }
      let(:record) { unit }
      let(:other) { create(:code_type) }
      let(:attributes) { { code: "FLOOR", name: "階" } }
    end

    it "システムで使う基本コードは、コードを変えられない" do
      patch "/api/v1/code_types/#{unit.id}", params: { code: "X" }, headers: sign_in(manager), as: :json

      expect([ response.status, unit.reload.code ]).to eq [ 422, "UNIT" ]
    end
  end

  describe "/api/v1/code_types/:id/code_values" do
    it_behaves_like "マスタの API" do
      let(:path) { "/api/v1/code_types/#{unit.id}/code_values" }
      let(:record) { create(:code_value, code_type: unit) }
      let(:other) { create(:code_value) }
      let(:attributes) { { name: "本", decimal_places: 0 } }
    end

    it "番号は自動で振り、送られたコードは使わない。別の店舗の親は 404" do
      path = "/api/v1/code_types/#{unit.id}/code_values"
      post path, params: { name: "本", code: "99999" }, headers: sign_in(manager), as: :json
      expect(response.parsed_body["code_value"]).to include("code" => "00001", "name" => "本")

      post path, params: { name: "孫", parent_id: create(:code_value).id }, headers: sign_in(manager), as: :json
      expect(response.status).to eq 404
    end
  end
end
