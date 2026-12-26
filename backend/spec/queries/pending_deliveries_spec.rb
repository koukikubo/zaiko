require "rails_helper"

RSpec.describe PendingDeliveries do
  let(:store) { create(:store) }
  let(:today) { Date.new(2026, 12, 16) }

  def order(delivery_date, status = "issued", store: self.store)
    create(:purchase_order, :issued, store:, business_date: delivery_date - 1, delivery_date:, status:)
  end

  def pending = described_class.call(store:, business_date: today)

  it "届く日が今日以前で発行済みのままの発注書を、仕分け画面を開いていなくても返す" do
    due = [ order(today - 1), order(today) ]
    order(today + 1)
    order(today, "received")
    order(today, "cancelled")
    order(today, store: create(:store))

    expect(pending.purchase_orders).to match_array due
    expect(pending).to be_any
    expect(pending.to_details).to include({ type: "purchase_order", id: due.first.id, supplier_name: due.first.supplier.name })
  end

  it "仕分け中の検品（発注外の納品を含む）を返す" do
    sorting = create(:receipt, store:, purchase_order: nil)
    create(:receipt, store:, purchase_order: nil, status: "completed", completed_by: create(:staff, store:),
                     completed_at: Time.current)
    create(:receipt)

    expect(pending).to have_attributes(purchase_orders: [], receipts: [ sorting ], any?: true)
  end

  it "残っていなければ any? は false" do
    order(today + 1)

    expect(pending).not_to be_any
  end
end
