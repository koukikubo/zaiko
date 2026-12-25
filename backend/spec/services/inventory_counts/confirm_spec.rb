require "rails_helper"

RSpec.describe InventoryCounts::Confirm do
  let(:placement) { create(:stock_location_item) }
  let(:store) { placement.store }
  let(:staff) { create(:staff, store:) }
  let(:now) { Time.zone.parse("2026-12-16 23:00") }
  let(:count) { InventoryCounts::Start.call(stock_location: placement.stock_location, staff:, now:) }

  def ledger(quantity, **attributes)
    create(:inventory_ledger_entry, store:, item: placement.item, stock_location: placement.stock_location, quantity:,
                                    **attributes)
  end

  # 帳簿 10 の下書きに、数えた残りを入れて確定する
  def confirm(counted_quantity)
    ledger(10)
    count.lines.sole.update!(counted_quantity:)
    yield if block_given?
    described_class.call(inventory_count: count, staff:, now:)
  end

  def differences = InventoryLedgerEntry.where(entry_type: "nightly_count")

  it "帳簿 10、残り 7 なら、−3 を通常の仕入先の単価で記録して確定する" do
    create(:supplier_item, store:, item: placement.item, is_primary: true, unit_price: 1280, units_per_purchase: 12)

    expect(confirm(7).reload).to have_attributes(status: "confirmed", confirmed_at: now)
    expect(differences.sole).to have_attributes(
      quantity: -3, unit_cost: "106.6667".to_d, item: placement.item, stock_location: placement.stock_location,
      business_date: Date.new(2026, 12, 16), inventory_count_line: count.lines.sole, recorded_by: staff
    )
  end

  it "残りが帳簿より多ければ、プラスで記録する（昼に補充を受けた場所）" do
    confirm(12)

    expect(differences.sole.quantity).to eq 2
  end

  it "差が 0 の明細と、数えていない明細は、台帳に書かない" do
    other = create(:stock_location_item, store:, stock_location: placement.stock_location)
    ledger(5, item: other.item)
    ledger(10)
    count.lines.find_by!(stock_location_item: placement).update!(counted_quantity: 10)
    described_class.call(inventory_count: count, staff:, now:)

    expect(differences).to be_empty
    expect(count.lines.find_by!(stock_location_item: other).counted_quantity).to be_nil
  end

  it "残りが 0（数えたら無かった）なら、帳簿の分をすべて引く" do
    confirm(0)

    expect(differences.sole.quantity).to eq(-10)
  end

  it "下書きの後に在庫が動いたら、確定する時点の帳簿で差を計算する" do
    confirm(7) { ledger(-1, entry_type: "transfer_out") }

    expect(differences.sole.quantity).to eq(-2)
    expect(count.lines.sole.reload.book_quantity).to eq 9
  end
end
