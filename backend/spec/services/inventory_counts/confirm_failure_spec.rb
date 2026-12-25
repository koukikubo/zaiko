require "rails_helper"

# 在庫チェックの確定の、断るとき・失敗したとき・競合したとき
RSpec.describe InventoryCounts::Confirm, "失敗と競合" do
  let(:placement) { create(:stock_location_item) }
  let(:store) { placement.store }
  let(:staff) { create(:staff, store:) }
  let(:now) { Time.zone.parse("2026-12-16 23:00") }
  let(:count) { InventoryCounts::Start.call(stock_location: placement.stock_location, staff:, now:) }

  before do
    create(:inventory_ledger_entry, store:, item: placement.item, stock_location: placement.stock_location, quantity: 10)
    count.lines.sole.update!(counted_quantity: 7)
  end

  def confirm(staff: self.staff, now: self.now)
    described_class.call(inventory_count: InventoryCount.find(count.id), staff:, now:)
  end

  def differences = InventoryLedgerEntry.where(entry_type: "nightly_count")

  it "2回確定しても台帳は1回分で、2回目も確定済みの在庫チェックを返す" do
    confirm

    expect(confirm(now: now + 1.minute).confirmed_at).to eq now
    expect(differences.count).to eq 1
  end

  it "下書きの後に、届く日を迎えた発注書や仕分け中の検品が現れたら確定しない" do
    order = create(:purchase_order, :issued, store:) # 届く日は 12/16
    expect { confirm }.to raise_error(ServiceError::PreconditionFailed) { expect(it.details.purchase_orders).to eq [ order ] }

    order.update!(status: "cancelled")
    create(:receipt, store:, purchase_order: nil)
    expect { confirm }.to raise_error(ServiceError::PreconditionFailed)
    expect(differences).to be_empty
  end

  it "営業日の区切りの直前までは確定でき、過ぎたら断る" do
    boundary = Time.zone.parse("2026-12-17 04:00")

    expect { confirm(now: boundary) }.to raise_error(ServiceError::Conflict)
    expect(confirm(now: boundary - 1.second).business_date).to eq Date.new(2026, 12, 16)
  end

  it "別の店舗のスタッフは断る。開いた後に変わっていたら競合にする" do
    expect { confirm(staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)

    InventoryCount.find(count.id).touch
    expect { described_class.call(inventory_count: count, staff:, now:) }.to raise_error(ActiveRecord::StaleObjectError)
  end

  it "最後の更新で失敗したら、台帳も状態も元のまま" do
    allow_any_instance_of(InventoryCount).to receive(:update!).and_raise(ActiveRecord::StatementInvalid)

    expect { confirm }.to raise_error(ActiveRecord::StatementInvalid)
    expect(differences).to be_empty
    expect(count.reload.status).to eq "draft"
  end

  context "2人が同時に確定したとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "後の人は先の人が終わるのを待ち、台帳は1回分のまま" do
      opened = InventoryCount.find(count.id) # 後の人が、確定する前に開いた画面
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          InventoryCount.transaction do
            confirm
            locked << true
            wait_until_another_connection_is_blocked
          end
        end
      end
      locked.pop
      result = described_class.call(inventory_count: opened, staff:, now:)

      first.join
      expect(result).to be_confirmed
      expect(differences.count).to eq 1
    end
  end
end
