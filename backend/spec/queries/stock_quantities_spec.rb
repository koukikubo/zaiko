require "rails_helper"

RSpec.describe StockQuantities do
  let(:store) { create(:store) }
  let(:beer) { create(:item, store:) }
  let(:fridge) { create(:stock_location, store:) }
  let(:counter) { create(:stock_location, store:) }
  let(:today) { Date.new(2026, 12, 16) }

  def record(entry_type, quantity, stock_location: fridge, **attributes)
    create(:inventory_ledger_entry, store:, item: beer, stock_location:, business_date: today,
                                    entry_type:, quantity:, **attributes)
  end

  def reason(code) = create(:code_value, code_type: create(:code_type, store:, code:))

  it "仕入・在庫チェックの差・ロス・移動・訂正を混ぜても、場所ごとの合計が正しい" do
    received = record("receive", 10, receipt_line: create(:receipt_line, store:))
    record("nightly_count", "-1.5", inventory_count_line: create(:inventory_count_line, store:))
    record("loss", -2, reason_code: reason("LOSS_REASON"))
    record("transfer_out", -3)
    record("transfer_in", 3, stock_location: counter)
    # 仕入は 10 ではなく 8 だった、という訂正
    correction = reason("CORRECTION_REASON")
    record("reversal", -10, reverses_entry: received, reason_code: correction)
    record("adjust", 8, reason_code: correction)

    expect(described_class.call(store:)).to eq([ beer.id, fridge.id ] => 1.5, [ beer.id, counter.id ] => 3)
  end

  it "指定した業務日付の終わりの数を出す（その日は含み、翌日からは含めない）" do
    [ [ today - 1, 1 ], [ today, 10 ], [ today + 1, 100 ] ].each do |business_date, quantity|
      record("transfer_in", quantity, business_date:)
    end

    expect(described_class.call(store:, as_of: today)[[ beer.id, fridge.id ]]).to eq 11
    expect(described_class.call(store:)[[ beer.id, fridge.id ]]).to eq 111
  end

  it "記録のない商品と場所は 0" do
    expect(described_class.call(store:)[[ beer.id, fridge.id ]]).to eq 0
  end

  it "別の店舗の記録は、その店舗の商品や場所を指定しても含めない" do
    other = create(:inventory_ledger_entry)

    expect(described_class.call(store:)).to be_empty
    expect(described_class.call(store:, items: other.item, stock_locations: other.stock_location)).to be_empty
  end

  it "商品と保管場所で絞り込める。0件の指定は「絞り込みなし」にしない" do
    record("transfer_in", 5)
    record("transfer_in", 7, stock_location: counter)

    expect(described_class.call(store:, stock_locations: counter)).to eq([ beer.id, counter.id ] => 7)
    expect(described_class.call(store:, items: [ beer ]).size).to eq 2
    expect(described_class.call(store:, items: [])).to be_empty
  end

  it "商品が増えても、SQL は1回だけ" do
    create_list(:item, 3, store:).each { create(:inventory_ledger_entry, store:, item: it, stock_location: fridge) }
    queries = []
    count = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" }

    ActiveSupport::Notifications.subscribed(count, "sql.active_record") { described_class.call(store:) }
    expect(queries.size).to eq 1
  end
end
