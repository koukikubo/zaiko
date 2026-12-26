require "rails_helper"

RSpec.describe AuditedSlip do
  let(:store) { create(:store) }
  let(:date) { Date.new(2026, 12, 15) }

  def events(subject) = AuditEvent.where(subject:).order(:id).pluck(:event, :business_date)

  it "発注書の発行と取り消し、仕分完了、在庫チェックの確定を、伝票日付つきで残す" do
    order = create(:purchase_order, :issued, store:, business_date: date)
    order.update!(status: "cancelled")
    receipt = create(:receipt, store:, business_date: date)
    receipt.update!(status: "completed", completed_by: create(:staff, store:), completed_at: Time.current, business_date: date + 1)
    count = create(:inventory_count, store:, business_date: date)
    count.update!(status: "confirmed", confirmed_at: Time.current)

    expect(events(order)).to eq [ [ "issued", date ], [ "cancelled", date ] ]
    expect(events(receipt)).to eq [ [ "completed", date + 1 ] ]
    expect(events(count)).to eq [ [ "confirmed", date ] ]
  end

  it "台帳は、人が登録するロスと訂正だけを残す" do
    reason = create(:code_value, code_type: create(:code_type, store:, code: CodeType::LOSS_REASON))
    loss = create(:inventory_ledger_entry, store:, entry_type: "loss", quantity: -1, reason_code: reason, business_date: date)

    expect(events(loss)).to eq [ [ "loss", date ] ]
    expect(events(create(:inventory_ledger_entry, store:))).to be_empty
  end
end
