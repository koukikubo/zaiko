require "rails_helper"

RSpec.describe "/api/v1/suppliers", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }

  it_behaves_like "マスタの API" do
    let(:path) { "/api/v1/suppliers" }
    let(:record) { create(:supplier, store:) }
    let(:other) { create(:supplier) }
    let(:attributes) { { name: "魚市場", name_kana: "うおいちば", addressee: "魚市場 御中" } }
  end

  it "版がなければ 422、古ければ 409、別の店舗の発注方法は 404 で、変わらない" do
    supplier = create(:supplier, store:, name: "前")
    method = create(:code_value, code_type: create(:code_type, code: CodeType::ORDER_METHOD))
    [ {}, { lock_version: 9 }, { lock_version: 0, order_method_code_id: method.id } ].zip([ 422, 409, 404 ]) do |bad, status|
      patch "/api/v1/suppliers/#{supplier.id}", params: { name: "後", **bad }, headers: sign_in(manager), as: :json
      expect(response.status).to eq status
    end
    expect(supplier.reload.name).to eq "前"
  end

  it "一覧はページに分け、続きがあれば次のページの番号を返す" do
    stub_const("Api::V1::MastersController::PAGE_SIZE", 1)
    first, second = %w[あ い].map { create(:supplier, store:, name_kana: it) }
    sign_in(manager)

    get "/api/v1/suppliers"
    expect(response.parsed_body).to match("suppliers" => [ include("id" => first.id) ], "next_page" => 2)
    get "/api/v1/suppliers?page=2"
    expect(response.parsed_body).to match("suppliers" => [ include("id" => second.id) ], "next_page" => nil)
  end

  it "1件を返す。別の店舗のものは 404、ログインしていなければ 401" do
    get "/api/v1/suppliers"
    expect(response.status).to eq 401

    supplier = create(:supplier, store:)
    sign_in(manager)
    get "/api/v1/suppliers/#{supplier.id}"
    expect(response.parsed_body["supplier"]).to include("name" => supplier.name, "lock_version" => 0)
    get "/api/v1/suppliers/#{create(:supplier).id}"
    expect(response.status).to eq 404
  end
end
