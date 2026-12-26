require "rails_helper"

RSpec.describe Receipts::SaveDraft do
  let(:line) { create(:receipt_line) } # 24本の予定
  let(:receipt) { Receipt.find(line.receipt_id) }
  let(:store) { receipt.store }
  let(:staff) { create(:staff, store:) }
  let(:diff) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::RECEIPT_DIFF)) }

  def save(staff: self.staff, receipt: self.receipt, **attributes)
    described_class.call(receipt:, staff:, lines: [ { id: line.id, **attributes } ])
  end

  it "予定と違った数と理由を保存し、版を上げる。送らなかった項目は変えない" do
    expect { save(received_quantity: "20", diff_code_id: diff.id) }.to change { Receipt.find(receipt.id).lock_version }.by(1)

    expect(line.reload).to have_attributes(received_quantity: 20, planned_quantity: 24, diff_code: diff, unit_price: 1280)
  end

  it "保存の後は、前の版を見ていた人は保存も完了もできない" do
    old = Receipt.find(receipt.id)
    save(unit_price: "500")

    expect { save(receipt: old, unit_price: "1") }.to raise_error(ActiveRecord::StaleObjectError)
    expect { Receipts::Complete.call(receipt: old, staff:, now: Time.current) }.to raise_error(ActiveRecord::StaleObjectError)
  end

  it "理由のない差・別の店舗の理由・別の検品の明細・完了した検品は失敗し、変わらない" do
    expect { save(received_quantity: "20") }.to raise_error(ActiveRecord::RecordInvalid)
    expect { save(received_quantity: "20", diff_code_id: create(:code_value).id) }.to raise_error(ActiveRecord::RecordNotFound)
    expect { save(id: create(:receipt_line).id) }.to raise_error(ActiveRecord::RecordNotFound)
    expect { save(staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)

    receipt.update!(status: "completed", completed_by: staff, completed_at: Time.current)
    expect { save(received_quantity: "24") }.to raise_error(ServiceError::Conflict)
    expect(line.reload.received_quantity).to eq 24
  end
end
