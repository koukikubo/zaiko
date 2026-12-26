require "rails_helper"

RSpec.describe "/api/v1/items", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }
  let(:item) { create(:item, store:) }

  it_behaves_like "マスタの API" do
    let(:path) { "/api/v1/items" }
    let(:record) { item }
    let(:other) { create(:item) }
    let(:attributes) { { name: "鯛", name_kana: "たい", **item.slice(:item_category_id, :base_unit_code_id) } }
  end

  it "よみがなの先頭か、名前の一部で探せる。% は文字として扱う" do
    beer = create(:item, store:, name: "生ビール樽", name_kana: "なまびーるたる")
    create(:item, store:, name: "鯛", name_kana: "たい")
    sign_in(manager)

    { "なま" => [ beer.id ], "ビール" => [ beer.id ], "たる" => [], "%" => [] }.each do |q, ids|
      get "/api/v1/items", params: { q: }
      expect(response.parsed_body["items"].pluck("id")).to eq ids
    end
  end

  it "在庫の記録がある商品は、在庫単位を変えられない" do
    unit = create(:code_value, code_type: item.base_unit.code_type)
    location = create(:stock_location, store:)
    InventoryLedgerEntry.create!(store:, item:, stock_location: location, business_date: Date.new(2026, 12, 16),
                                 operation_id: SecureRandom.uuid, entry_type: "transfer_in", quantity: 1, unit_cost: 0,
                                 recorded_by: manager)
    patch "/api/v1/items/#{item.id}", params: { base_unit_code_id: unit.id, lock_version: 0 }, headers: sign_in(manager),
                                      as: :json

    expect(response.parsed_body.dig("error", "details")).to eq [ { "field" => "base_unit", "code" => "in_use" } ]
  end
end
