require "rails_helper"

RSpec.describe "/api/v1/suppliers", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }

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
