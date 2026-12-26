require "rails_helper"

RSpec.describe "/api/v1/purchase_orders", type: :request do
  let(:order) { create(:purchase_order, :issued) }
  let(:headers) { sign_in(create(:staff, store: order.store)) }

  it "新しい順に一覧を返し、状態で絞れる。別の店舗のものは出ない" do
    newer = create(:purchase_order, store: order.store, business_date: order.business_date + 1)
    create(:purchase_order, :issued)
    headers

    { "" => [ newer.id, order.id ], "?status=issued" => [ order.id ], "?status=x" => [] }.each do |query, ids|
      get "/api/v1/purchase_orders#{query}"
      expect(response.parsed_body["purchase_orders"].pluck("id")).to eq ids
    end
  end

  it "発注書を取り消す。別の店舗のものは 404" do
    post("/api/v1/purchase_orders/#{order.id}/cancel", headers:)
    expect(response.parsed_body["purchase_order"]).to include(
      "id" => order.id, "status" => "cancelled", "cancelled_at" => be_present,
      "cancelled_by" => { "id" => order.reload.cancelled_by_staff_id, "name" => order.cancelled_by.name }
    )

    post("/api/v1/purchase_orders/#{create(:purchase_order, :issued).id}/cancel", headers:)
    expect(response.status).to eq 404
  end
end
