require "rails_helper"

RSpec.describe SupplierItems::MakePrimary do
  let!(:old_primary) { create(:supplier_item, is_primary: true) }
  let!(:candidate) { create(:supplier_item, store: old_primary.store, item: old_primary.item) }

  it "古い方を外してから新しい方を付け、通常の仕入先は1件のまま" do
    described_class.call(supplier_item: candidate)

    expect(old_primary.reload).to have_attributes(is_primary: false, lock_version: 1)
    expect(candidate.reload.is_primary).to be true
    expect(old_primary.item.supplier_items.where(is_primary: true).count).to eq 1
  end

  it "すでに通常の仕入先なら、何も変えずに DB の最新の状態を返す" do
    stale_candidate = SupplierItem.find(candidate.id)
    described_class.call(supplier_item: candidate)

    expect(described_class.call(supplier_item: stale_candidate)).to have_attributes(is_primary: true, lock_version: 1)
  end

  it "通常だった頃に読んだ古い行を渡されたら、競合として何も変えない" do
    stale_old_primary = SupplierItem.find(old_primary.id)
    described_class.call(supplier_item: candidate)

    expect { described_class.call(supplier_item: stale_old_primary) }.to raise_error(ActiveRecord::StaleObjectError)
    expect(candidate.reload.is_primary).to be true
  end

  it "別の人が先に直していたら（楽観ロック）、古い方も外さずに例外を返す" do
    SupplierItem.find(candidate.id).update!(units_per_purchase: 2)

    expect { described_class.call(supplier_item: candidate) }.to raise_error(ActiveRecord::StaleObjectError)
    expect(old_primary.reload.is_primary).to be true
  end

  it "無効な仕入先は通常にできない" do
    candidate.update!(active: false)

    expect { described_class.call(supplier_item: candidate) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(old_primary.reload.is_primary).to be true
  end

  context "2人が同時に切り替えたとき" do
    self.use_transactional_tests = false

    after { [ SupplierItem, Supplier, Item, ItemCategory, CodeValue, CodeType, Store ].each(&:delete_all) }

    it "後の人は先の人の切り替えが終わるのを待ち、通常の仕入先は1件のまま" do
      third = create(:supplier_item, store: old_primary.store, item: old_primary.item)
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          SupplierItem.transaction do
            described_class.call(supplier_item: SupplierItem.find(candidate.id))
            locked << true
            wait_until_another_connection_is_blocked # 後の人が鍵を待ち始めるまで待つ
          end
        end
      end
      locked.pop

      ActiveRecord::Base.connection_pool.with_connection { described_class.call(supplier_item: SupplierItem.find(third.id)) }

      first.join
      expect(SupplierItem.where(is_primary: true).pluck(:id)).to eq [ third.id ]
    end
  end
end
