require "rails_helper"

RSpec.describe PurchaseOrders::Cancel do
  let(:order) { create(:purchase_order, :issued) }
  let(:staff) { create(:staff, store: order.store) }

  let(:now) { Time.zone.parse("2026-12-15 23:30") }

  def cancel(staff: self.staff, now: self.now) = described_class.call(purchase_order: PurchaseOrder.find(order.id), staff:, now:)

  it "取り消すと、同じ仕入先へ同じ日に出し直せる。二度押ししても同じ結果を返す" do
    expect(cancel).to be_cancelled
    expect(cancel).to be_cancelled
    expect(create(:purchase_order, :issued, sequence: 2, **order.slice(:store, :supplier, :business_date).symbolize_keys)).to be_persisted
  end

  it "取り消した人と日時を残す。ほかの人が後から押しても、最初の記録のまま" do
    cancel
    cancel(staff: create(:staff, store: order.store), now: now + 1.minute)

    expect(order.reload).to have_attributes(cancelled_by: staff, cancelled_at: now)
    expect { order.update_column(:cancelled_at, nil) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "仕分けを始めた発注書・受け取り済みの発注書は取り消せない" do
    receipt = create(:receipt, store: order.store, purchase_order: order)
    expect { cancel }.to raise_error(ServiceError::Conflict)

    receipt.destroy!
    order.received!
    expect { cancel }.to raise_error(ServiceError::Conflict)
    expect(order.reload).to be_received
  end

  it "別の店舗のスタッフは断る" do
    expect { cancel(staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)
  end
end
