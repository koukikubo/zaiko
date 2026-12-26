require "rails_helper"

RSpec.describe Audited do
  let(:supplier_item) { create(:supplier_item) }
  let(:staff) { create(:staff, store: supplier_item.store) }

  def last_event = AuditEvent.order(:id).last

  it "モデルを足したら、操作の記録に残すかを必ず決める" do
    Rails.application.eager_load!
    # 伝票と台帳は AuditedSlip など、端末とログインは AuditLog で残す
    recorded_elsewhere = [ PurchaseOrder, PurchaseOrderLine, PurchaseOrderAllocation, Receipt, ReceiptLine, InventoryCount,
                           InventoryCountLine, InventoryLedgerEntry, Device, Session, AuditEvent ]

    expect(ApplicationRecord.descendants.reject { it.include?(described_class) }).to match_array recorded_elsewhere
  end

  it "変えた項目の前後と、操作した人を残す。変わらない保存・版だけの変更は残さない" do
    supplier_item.change_unit_price(1280, staff:)
    Current.set(staff:) { supplier_item.save! }

    expect(last_event).to have_attributes(store: supplier_item.store, event: "updated", subject: supplier_item, staff:)
    expect(last_event.changed_values).to include("unit_price" => %w[0.0 1280.0])
    expect { supplier_item.save! && supplier_item.touch }.not_to change(AuditEvent, :count)
  end

  it "パスワードは、変えたことだけを残し、値は残さない" do
    staff.update!(password: "new-password")

    expect(last_event.changed_values).to eq("password_digest" => %w[*** ***])
  end

  it "保存を取り消すと、記録も残らない" do
    supplier_item
    expect do
      ActiveRecord::Base.transaction(requires_new: true) { supplier_item.update!(active: false) && raise(ActiveRecord::Rollback) }
    end.not_to change(AuditEvent, :count)
  end

  context "店舗の行に鍵をかけた処理と重なったとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "マスタの行より先に店舗の行で待つので、互いに待ち合わない" do
      locked = Queue.new.tap { supplier_item }
      order = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          Store.transaction do
            Store.lock.find(supplier_item.store_id)
            locked << true
            wait_until_another_connection_is_blocked
            SupplierItem.lock.find(supplier_item.id)
          end
        end
      end
      locked.pop

      expect { supplier_item.update!(units_per_purchase: 6) }.to change(AuditEvent, :count).by(1)
      expect(order.value).to eq supplier_item
    end
  end
end
