require "rails_helper"

RSpec.describe "/api/v1/proof_list", type: :request do
  let(:order) { create(:purchase_order, :issued, business_date: Date.new(2026, 12, 15)) }
  let(:period) { { from: "2026-12-15", to: "2026-12-15" } }

  before { create(:purchase_order_line, store: order.store, purchase_order: order, item_name_snapshot: "=1+1") }

  def fetch(format = "", role: :manager, **params)
    sign_in(create(:staff, store: order.store, role:))
    get "/api/v1/proof_list#{format}", params: { **period, **params }
    response
  end

  it "画面用の JSON・PDF・CSV で返す。CSV では、式として動く文字を無害にする" do
    expect(fetch.parsed_body["rows"].sole).to include("slip" => "発注書", "number" => order.id, "after" => "2.0")
    expect(fetch(".pdf").body).to start_with("%PDF")
    expect(fetch(".csv", history: true).body.force_encoding("UTF-8")).to start_with("\uFEFF伝票日付").and include(",'=1+1,")
    expect(Reports::ProofSheet.allocate.send(:safe, "-3.5")).to eq "-3.5"
  end

  it "スタッフは 403。日付の逆転・長すぎる期間・決まっていない見方は 400" do
    expect(fetch(role: :staff).status).to eq 403
    [ { to: "2026-12-14" }, { to: "2027-01-15" }, { basis: "x" } ].each { expect(fetch(**it).status).to eq 400 }
  end
end
