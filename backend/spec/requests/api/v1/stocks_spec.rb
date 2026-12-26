require "rails_helper"

RSpec.describe "/api/v1/stocks", type: :request do
  let(:placement) { create(:stock_location_item, par_quantity: 10) }
  let(:store) { placement.store }

  before { sign_in(create(:staff, store:)) }

  def add(placement, quantity)
    create(:inventory_ledger_entry, store:, **placement.slice(:item, :stock_location).symbolize_keys, quantity:)
  end

  def count(date, counted_quantity, **attributes)
    inventory_count = create(:inventory_count, store:, stock_location: placement.stock_location, business_date: date, **attributes)
    create(:inventory_count_line, store:, inventory_count:, stock_location_item: placement, counted_quantity:)
  end

  def stocks(**params) = get("/api/v1/stocks", params:) && response.parsed_body["stocks"]

  it "今の数・定数との過不足・最後に数えた日時を返す。数えなかった日と確定前は、数えたことにしない" do
    2.times { add(placement, 3) }
    counted_at = Time.zone.parse("2026-12-15 23:00")
    count(Date.new(2026, 12, 15), 6, status: "confirmed", confirmed_at: counted_at)
    count(Date.new(2026, 12, 16), nil, status: "confirmed", confirmed_at: counted_at + 1.day)
    count(Date.new(2026, 12, 17), 6)

    expect(stocks.sole).to include("stock_location_item_id" => placement.id, "quantity" => "6.0", "par_quantity" => "10.0",
                                   "difference" => "-4.0", "last_counted_at" => counted_at.as_json)
  end

  it "記録のない商品は 0 で出す。無効にした置き場所は、在庫が残っているときだけ出す" do
    left_over, _empty = Array.new(2) { create(:stock_location_item, store:, active: false) }
    add(left_over, 1)

    expect(stocks.to_h { it.values_at("stock_location_item_id", "quantity") }).to eq(placement.id => "0.0", left_over.id => "1.0")
  end

  it "商品・保管場所・商品名で絞れる" do
    other = create(:stock_location_item, store:, item: create(:item, store:, name: "醤油", name_kana: "しょうゆ"))

    { item_id: other.item_id, stock_location_id: other.stock_location_id, q: "しょう" }.each do |key, value|
      expect(stocks(key => value).pluck("stock_location_item_id")).to eq [ other.id ]
    end
  end
end
