require "rails_helper"

RSpec.describe "/api/v1/purchase_orders/:id/sheet", type: :request do
  let(:line) { create(:purchase_order_line, item_name_snapshot: "ビール", purchase_unit_name_snapshot: "ケース", quantity: "2.5") }
  let(:order) { line.purchase_order }

  before do
    order.update!(status: "issued", issued_by: create(:staff, store: order.store), issued_at: Time.current)
    sign_in(create(:staff, store: order.store))
  end

  it "発注書を PDF で返す。中身は発注したときの控えのまま" do
    line.supplier_item.item.update!(name: "新しい名前")
    get "/api/v1/purchase_orders/#{order.id}/sheet"

    expect([ response.status, response.media_type ]).to eq [ 200, "application/pdf" ]
    expect(response.body).to start_with("%PDF")
    expect(Reports::OrderSheet.new(order).section.rows).to eq [ [ "ビール", "2.5", "ケース" ] ]
  end

  it "追加の発注書には断り書きを付ける。先のものが取り消し済みなら付けない" do
    second = create(:purchase_order, :issued, sequence: 2, **order.slice(:store, :supplier, :business_date).symbolize_keys)
    notes = [ second, order ].map { Reports::OrderSheet.new(it).notes.last.include?("追加の発注") }
    expect(notes).to eq [ true, false ]

    order.update!(status: "cancelled")
    expect(Reports::OrderSheet.new(second).notes.last).not_to include("追加の発注")
  end

  it "取り消した発注書は 409、別の店舗のものは 404" do
    order.update!(status: "cancelled")
    { order => 409, create(:purchase_order, :issued) => 404 }.each do |target, status|
      get "/api/v1/purchase_orders/#{target.id}/sheet"
      expect(response.status).to eq status
    end
  end
end
