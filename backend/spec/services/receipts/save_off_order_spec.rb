require "rails_helper"

RSpec.describe Receipts::SaveOffOrder do
  let(:supplier_item) { create(:supplier_item, units_per_purchase: 12) }
  let(:store) { supplier_item.store }
  let(:staff) { create(:staff, store:) }
  let(:now) { Time.zone.parse("2026-12-15 10:00") }
  let(:idempotency_key) { SecureRandom.uuid }

  def line(received_quantity = 3, item: supplier_item.item, **line)
    { supplier_item_id: supplier_item.id, stock_location_item_id: create(:stock_location_item, store:, item:).id,
      received_quantity:, unit_price: "600", **line }
  end

  def save(*lines, **options)
    described_class.create(store:, supplier: supplier_item.supplier, staff:, lines:, idempotency_key:, now:, **options)
  end

  it "検品を作り、仕分完了で台帳に入る。それまでは夜の在庫チェックを始められない" do
    receipt = save(line)
    expect(receipt).to have_attributes(status: "sorting", purchase_order: nil, business_date: Date.new(2026, 12, 15))
    expect(PendingDeliveries.call(store:, business_date: Date.new(2026, 12, 15)).receipts).to eq [ receipt ]

    Receipts::Complete.call(receipt:, staff:, now:)
    expect(InventoryLedgerEntry.sole).to have_attributes(entry_type: "receive", quantity: 3, unit_cost: 50)
    expect(supplier_item.reload.unit_price).to eq 600
  end

  it "同じ番号の2回目は、先に作った検品を返す" do
    expect(save(line)).to eq save(line)
    expect(ReceiptLine.count).to eq 1
  end

  it "置き場所と違う商品・別の仕入先の商品・別の店舗の場所やスタッフ・無効な仕入先は断り、何も残さない" do
    other_placement = { stock_location_item_id: create(:stock_location_item).id }

    expect { save(line, line(item: create(:item, store:))) }.to raise_error(ActiveRecord::RecordInvalid)
    expect { save(line(supplier_item_id: create(:supplier_item, store:).id)) }.to raise_error(ActiveRecord::RecordNotFound)
    expect { save(line(**other_placement)) }.to raise_error(ActiveRecord::RecordNotFound)
    expect { save(line, staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)
    supplier_item.supplier.update!(active: false)
    expect { save(line) }.to raise_error(ActiveRecord::RecordNotFound)
    expect(Receipt.count).to eq 0
  end
end
