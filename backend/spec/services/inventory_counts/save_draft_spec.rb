require "rails_helper"

RSpec.describe InventoryCounts::SaveDraft do
  let(:placement) { create(:stock_location_item) }
  let(:staff) { create(:staff, store: placement.store) }
  let(:now) { Time.zone.parse("2026-12-16 23:00") }
  let(:count) { InventoryCounts::Start.call(stock_location: placement.stock_location, staff:, now:) }
  let(:line) { count.lines.sole }

  def save(counted_quantity, id: line.id, staff: self.staff)
    described_class.call(inventory_count: count, staff:, lines: [ { id:, counted_quantity: } ])
  end

  it "数えた残りを保存し、版を上げる。空を送ると「数えていない」に戻る" do
    expect { save("7.5") }.to change { InventoryCount.find(count.id).lock_version }.by(1)
    expect(line.reload.counted_quantity).to eq 7.5

    count.reload
    save("")
    expect(line.reload.counted_quantity).to be_nil
  end

  it "保存の後は、前の版を見ていた人は保存も確定もできない" do
    save("7")

    expect { save("8") }.to raise_error(ActiveRecord::StaleObjectError)
    expect { InventoryCounts::Confirm.call(inventory_count: count, staff:, now:) }.to raise_error(ActiveRecord::StaleObjectError)
  end

  it "確定済み・別の在庫チェックの明細・別の店舗のスタッフは失敗し、何も変わらない" do
    expect { save("7", staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)
    expect { save("7", id: 0) }.to raise_error(ActiveRecord::RecordNotFound)
    expect { save("-1") }.to raise_error(ActiveRecord::RecordInvalid)

    InventoryCounts::Confirm.call(inventory_count: count, staff:, now:)
    count.reload
    expect { save("7") }.to raise_error(ServiceError::Conflict)
    expect(line.reload.counted_quantity).to be_nil
  end
end
