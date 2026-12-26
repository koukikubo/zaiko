require "rails_helper"

RSpec.describe PurchaseOrders::Cancel do
  let(:order) { create(:purchase_order, :issued) }
  let(:staff) { create(:staff, store: order.store) }

  def cancel(staff: self.staff) = described_class.call(purchase_order: PurchaseOrder.find(order.id), staff:)

  it "取り消すと、同じ仕入先へ同じ日に出し直せる。二度押ししても同じ結果を返す" do
    expect(cancel).to be_cancelled
    expect(cancel).to be_cancelled
    expect(create(:purchase_order, :issued, sequence: 2, **order.slice(:store, :supplier, :business_date).symbolize_keys)).to be_persisted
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
