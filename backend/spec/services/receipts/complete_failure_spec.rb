require "rails_helper"

# 仕分完了の、通しの流れと、失敗したとき・競合したとき
RSpec.describe Receipts::Complete, "通し・失敗・競合" do
  let(:line) { create(:receipt_line, unit_price: 500) }
  let(:receipt) { line.receipt }
  let(:staff) { create(:staff, store: receipt.store) }
  let(:now) { Time.zone.parse("2026-12-17 07:00") }

  before { receipt.purchase_order.update!(status: "issued", issued_by: staff, issued_at: now - 1.day) }

  def complete(staff: self.staff) = described_class.call(receipt: Receipt.find(receipt.id), staff:, now:)

  it "仕分け画面を開いて完了すると、2か所への振り分け予定がそのまま在庫になる" do
    order = create(:purchase_order, :issued, store: receipt.store)
    order_line = create(:purchase_order_line, store: order.store, purchase_order: order)
    allocations = [ 20, 4 ].map do |planned_quantity|
      create(:purchase_order_allocation, store: order.store, purchase_order_line: order_line, planned_quantity:)
    end
    started = Receipts::Start.call(purchase_order: order, idempotency_key: SecureRandom.uuid, now:)
    described_class.call(receipt: started, staff:, now:)

    expected = allocations.to_h { [ it.stock_location_item.values_at(:item_id, :stock_location_id), it.planned_quantity ] }
    expect(StockQuantities.call(store: order.store)).to eq expected
    expect(InventoryLedgerEntry.distinct.count(:operation_id)).to eq 1
  end

  it "最後の更新で失敗したら、台帳も状態も単価も元のまま" do
    allow_any_instance_of(PurchaseOrder).to receive(:received!).and_raise(ActiveRecord::StatementInvalid)

    expect { complete }.to raise_error(ActiveRecord::StatementInvalid)
    expect(InventoryLedgerEntry.count).to eq 0
    expect(receipt.reload.status).to eq "sorting"
    expect(line.supplier_item.reload.unit_price).to eq 0
  end

  it "別の店舗のスタッフ・無効なスタッフは断る" do
    [ create(:staff), create(:staff, store: receipt.store, active: false) ].each do |staff|
      expect { complete(staff:) }.to raise_error(ServiceError::Forbidden)
    end
  end

  it "開いた後に別の人が検品を直していたら、競合として何も変えない" do
    stale = Receipt.find(receipt.id)
    receipt.touch

    expect { described_class.call(receipt: stale, staff:, now:) }.to raise_error(ActiveRecord::StaleObjectError)
  end

  it "仕分けの途中で発注書が取り消されていたら断る" do
    receipt.purchase_order.update!(status: "cancelled")

    expect { complete }.to raise_error(ServiceError::Conflict)
  end

  context "2人が同時に押したとき" do
    self.use_transactional_tests = false

    # 台帳は DELETE できないので、店舗から参照をたどって全部を空にする
    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "後の人は先の人が終わるのを待ち、台帳は1回分のまま" do
      other = create(:staff, store: receipt.store)
      opened = Receipt.find(receipt.id) # 後の人が、完了する前に開いた画面
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          Receipt.transaction do
            complete
            locked << true
            wait_until_another_connection_is_blocked
          end
        end
      end
      locked.pop

      result = described_class.call(receipt: opened, staff: other, now:)

      first.join
      expect(result).to have_attributes(status: "completed", completed_by: staff)
      expect(InventoryLedgerEntry.count).to eq 1
    end
  end
end
