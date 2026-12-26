require "rails_helper"

RSpec.describe "/api/v1/inventory_ledger_entries/record_loss", type: :request do
  let(:placement) { create(:stock_location_item) }
  let(:store) { placement.store }
  let(:reason) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::LOSS_REASON)) }
  let(:headers) { sign_in(create(:staff, store:)) }
  let(:operation_id) { SecureRandom.uuid }

  before { create(:inventory_ledger_entry, store:, **placement.slice(:item, :stock_location).symbolize_keys, quantity: 5) }

  def record(quantity, **params)
    post "/api/v1/inventory_ledger_entries/record_loss", headers:, as: :json,
         params: { stock_location_item_id: placement.id, quantity:, reason_code_id: reason.id, operation_id:, **params }
  end

  it "スタッフがロスを登録する。二度押ししても1回分で、種類で絞って見られる" do
    2.times { record("1.5") }
    expect(response.status).to eq 201

    get "/api/v1/inventory_ledger_entries", params: { entry_type: "loss" }
    expect(response.parsed_body["inventory_ledger_entries"].sole).to include("quantity" => "-1.5", "reason" => reason.name)
  end

  it "在庫より多ければ、帳簿の数を添えて確かめてもらう。わかったうえで送り直すと登録する" do
    record("6")
    expect([ response.status, error_code ]).to eq [ 422, "confirmation_required" ]
    expect(response.parsed_body["error"]["details"]).to eq [ { "code" => "exceeds_stock", "stock_quantity" => "5.0" } ]

    record("6", acknowledged: [ "exceeds_stock" ])
    expect(response.status).to eq 201
  end

  it "別の店舗の商品・理由は 404、数でない値・0 以下・番号なしは断り、何も登録しない" do
    { stock_location_item_id: create(:stock_location_item).id, reason_code_id: create(:code_value).id }.each do |key, id|
      record("1", key => id)
      expect(response.status).to eq 404
    end
    { "x" => 400, "0" => 422, "-1" => 422 }.each { |quantity, status| record(quantity) && expect(response.status).to(eq(status)) }
    record("1", operation_id: "")
    expect(response.status).to eq 400
    expect(InventoryLedgerEntry.where(entry_type: "loss")).to be_empty
  end
end
