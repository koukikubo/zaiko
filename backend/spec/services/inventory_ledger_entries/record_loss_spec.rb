require "rails_helper"

RSpec.describe InventoryLedgerEntries::RecordLoss do
  let(:placement) { create(:stock_location_item) }
  let(:store) { placement.store }
  let(:staff) { create(:staff, store:) }
  let(:reason_code) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::LOSS_REASON)) }
  let(:now) { Time.zone.parse("2026-12-15 15:00") }
  let(:operation_id) { SecureRandom.uuid }
  before { create(:inventory_ledger_entry, store:, **placement.slice(:item, :stock_location).symbolize_keys, quantity: 5) }

  def losses = InventoryLedgerEntry.where(entry_type: "loss")

  def record(quantity, **overrides)
    described_class.call(stock_location_item: placement, quantity:, reason_code:, staff:, operation_id:, now:, **overrides)
  end

  it "理由つきで台帳から減らす。二度押ししても1回分" do
    create(:supplier_item, store:, item: placement.item, is_primary: true, unit_price: 1200, units_per_purchase: 12)
    loss = record(2)

    expect(loss).to have_attributes(entry_type: "loss", quantity: -2, unit_cost: 100, reason_code:, recorded_by: staff,
                                    business_date: Date.new(2026, 12, 15), item: placement.item)
    expect(record(2)).to eq loss
    expect(StockQuantities.call(store:).values).to eq [ 3 ]
  end

  it "帳簿の在庫より多ければ確かめてもらい、わかったうえなら登録する" do
    expect { record(6) }.to raise_error(ServiceError::ConfirmationRequired) do |error|
      expect(error.details).to eq [ { code: :exceeds_stock, stock_quantity: 5 } ]
    end
    expect(losses).to be_empty
    expect(record(5)).to be_persisted
    expect(record(1, operation_id: SecureRandom.uuid, acknowledged: [ "exceeds_stock" ]).quantity).to eq(-1)
  end

  it "その日に数え終わった場所なら、二重に減らさないよう確かめてもらう" do
    inventory_count = create(:inventory_count, store:, stock_location: placement.stock_location, status: "confirmed",
                                               business_date: Date.new(2026, 12, 15), confirmed_at: now)
    create(:inventory_count_line, store:, inventory_count:, stock_location_item: placement, counted_quantity: 5)

    expect { record(6, acknowledged: [ "exceeds_stock" ]) }.to raise_error(ServiceError::ConfirmationRequired) do |error|
      expect(error.details).to eq [ { code: :already_counted } ]
    end
    expect(record(1, acknowledged: [ "already_counted" ])).to be_persisted
  end

  it "0 以下・単位より細かい数・理由の種類違い・別の店舗のスタッフは断る" do
    placement.item.base_unit.update!(decimal_places: 0)
    other_reason = create(:code_value, code_type: create(:code_type, store:, code: CodeType::CORRECTION_REASON))

    [ 0, -1, BigDecimal("0.5") ].each { |quantity| expect { record(quantity) }.to raise_error(ActiveRecord::RecordInvalid) }
    expect { record(1, reason_code: other_reason) }.to raise_error(ActiveRecord::RecordInvalid)
    expect { record(1, staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)
    expect(losses).to be_empty
  end

  context "同じ登録が同時に2回届いたとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "後の方は先の方が終わるのを待ち、ロスは1回分のまま" do
      [ reason_code, staff, operation_id ]
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          InventoryLedgerEntry.transaction do
            record(2)
            locked << true
            wait_until_another_connection_is_blocked
          end
        end
      end
      locked.pop
      expect(record(2)).to eq losses.sole
      first.join
    end
  end
end
