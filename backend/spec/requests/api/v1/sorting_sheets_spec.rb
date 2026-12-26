require "rails_helper"

RSpec.describe "/api/v1/sorting_sheet", type: :request do
  let(:store) { create(:store) }
  let(:date) { Date.new(2026, 12, 16) }

  before { sign_in(create(:staff, store:)) }

  def allocate(location, planned_quantity, **order)
    purchase_order = create(:purchase_order, :issued, store:, delivery_date: date, business_date: date - 1, **order)
    placement = create(:stock_location_item, store:, stock_location: location)
    supplier_item = create(:supplier_item, store:, supplier: purchase_order.supplier, item: placement.item)
    line = create(:purchase_order_line, store:, purchase_order:, supplier_item:)
    create(:purchase_order_allocation, store:, purchase_order_line: line, stock_location_item: placement, planned_quantity:)
  end

  def places = response.parsed_body["stock_locations"]

  it "届く日の振り分け予定を、保管場所の並び順に返す。取り消し・別の日・別の店舗のものは出さない" do
    shelf, fridge = [ [ "棚", 2 ], [ "冷蔵庫", 1 ] ].map { |name, sort_order| create(:stock_location, store:, name:, sort_order:) }
    allocate(shelf, 3)
    allocate(fridge, "1.5").update!(from_unchecked: true)
    allocate(shelf, 9, status: "cancelled")
    allocate(shelf, 9, delivery_date: date + 1)
    create(:purchase_order_allocation)

    get "/api/v1/sorting_sheet", params: { delivery_date: "2026-12-16" }
    expect(places.map { [ it["name"], it["lines"].pluck("quantity") ] }).to eq [ [ "冷蔵庫", [ "1.5" ] ], [ "棚", [ "3.0" ] ] ]
    expect(places.first["lines"].sole).to include("item" => be_present, "unit" => "本", "supplier" => be_present, "from_unchecked" => true)
  end

  it "PDF では、未確認の予定に「（未確認）」と文字で添える" do
    allocate(create(:stock_location, store:), 3).update!(from_unchecked: true)
    allow(Reports::Pdf).to receive(:render)
    Reports::SortingSheet.new(store:, delivery_date: date).to_pdf

    expect(Reports::Pdf).to have_received(:render) { |sections:, **| expect(sections.sole.rows.sole.first).to end_with("（未確認）") }
  end

  it "PDF でも返す。届く物がない日も落ちず、日付がまちがっていれば 400" do
    get "/api/v1/sorting_sheet.pdf", params: { delivery_date: "2026-12-16" }
    expect([ response.status, response.media_type ]).to eq [ 200, "application/pdf" ]

    [ "x", "2026-02-30", nil ].each do |delivery_date|
      get "/api/v1/sorting_sheet", params: { delivery_date: }.compact
      expect(response.status).to eq 400
    end
  end
end
