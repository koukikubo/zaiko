require "rails_helper"

RSpec.describe InventoryLedgerEntries::Correct do
  let(:store) { create(:store) }
  let(:staff) { create(:staff, store:, role: "manager") }
  let(:reason_code) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::CORRECTION_REASON)) }
  let(:entry) { create(:inventory_ledger_entry, store:, entry_type: "receive", receipt_line: create(:receipt_line, store:)) }
  let(:now) { Time.zone.parse("2027-01-05 10:00") } # 元の記録は 2026-12-16 の仕入 +10

  def correct(correct_quantity, entry: self.entry, **overrides)
    described_class.call(entry:, correct_quantity:, reason_code:, staff:, now:, **overrides)
  end

  def stock(as_of: nil) = StockQuantities.call(store:, as_of:)[[ entry.item_id, entry.stock_location_id ]]

  it "打ち消す行と正しい行を、訂正した日の日付で足す。元の行と過去の日の数は変わらない" do
    reversal, adjust = correct(8)

    shared = { item: entry.item, stock_location: entry.stock_location, unit_cost: entry.unit_cost, reason_code:,
               recorded_by: staff, receipt_line: entry.receipt_line, business_date: Date.new(2027, 1, 5) }
    expect(reversal).to have_attributes(entry_type: "reversal", quantity: -10, reverses_entry: entry, **shared)
    expect(adjust).to have_attributes(entry_type: "adjust", quantity: 8, operation_id: reversal.operation_id, **shared)
    expect([ stock, stock(as_of: entry.business_date) ]).to eq [ 8, 10 ]
    expect(entry.reload.quantity).to eq 10
  end

  it "正しい数が 0 なら打ち消すだけで、元の行の前の数に戻る" do
    expect(correct(0).sole.entry_type).to eq "reversal"
    expect(stock).to eq 0
  end

  it "同じ行は2回訂正できない。訂正をまちがえたら、正しい行（adjust）をもう一度訂正する" do
    adjust = correct(8).last

    expect { correct(9) }.to raise_error(ServiceError::Conflict)
    correct(9, entry: adjust)
    expect(stock).to eq 9
  end

  it "打ち消しの行と移動の行は訂正できない" do
    [ correct(8).first, create(:inventory_ledger_entry, store:) ].each do |uncorrectable|
      expect { correct(1, entry: uncorrectable) }.to raise_error(ServiceError::Conflict)
    end
  end

  it "理由がない・理由の種類が違う・符号が逆なら断り、打ち消す行も残さない" do
    entry
    loss_reason = create(:code_value, code_type: create(:code_type, store:, code: CodeType::LOSS_REASON))

    expect { correct(8, reason_code: nil) }.to raise_error(ActiveRecord::RecordInvalid)
    expect { correct(8, reason_code: loss_reason) }.to raise_error(ActiveRecord::RecordInvalid)
    expect { correct(-8) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(InventoryLedgerEntry.all).to eq [ entry ]
  end

  it "在庫チェックの差は、プラスにもマイナスにも訂正できる" do
    line = create(:inventory_count_line, store:)
    count_entry = create(:inventory_ledger_entry, store:, entry_type: "nightly_count", quantity: -3, inventory_count_line: line)

    expect(correct(2, entry: count_entry).last).to have_attributes(quantity: 2, inventory_count_line: line)
  end

  it "管理者でないスタッフと、別の店舗の管理者は断る" do
    [ create(:staff, store:), create(:staff, role: "manager") ].each do |other|
      expect { correct(8, staff: other) }.to raise_error(ServiceError::Forbidden)
    end
  end

  context "2人が同時に同じ行を訂正したとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "後の人は先の人が終わるのを待ち、訂正は1回分のまま" do
      [ entry, reason_code, staff ]
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          InventoryLedgerEntry.transaction do
            correct(8)
            locked << true
            wait_until_another_connection_is_blocked
          end
        end
      end
      locked.pop

      expect { correct(9) }.to raise_error(ServiceError::Conflict)
      first.join
      expect(stock).to eq 8
    end
  end
end
