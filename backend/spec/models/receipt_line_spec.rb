require "rails_helper"

RSpec.describe ReceiptLine, type: :model do
  let(:line) { create(:receipt_line) }

  def reason(code) = create(:code_value, code_type: create(:code_type, store: line.store, code:))

  it "予定と違う数なら理由が要る。バリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(line.tap { it.received_quantity = 23 }, :diff_code)).to include(:blank)
    expect { line.update_column(:received_quantity, 23) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "理由は「検品の差異区分」の選択肢だけ" do
    line.received_quantity = 0

    expect(error_kinds(line.tap { it.diff_code = reason("LOSS_REASON") }, :diff_code)).to include(:wrong_code_type)
    expect(line.tap { it.diff_code = reason("RECEIPT_DIFF") }).to be_valid
  end

  it "別の発注書の振り分け予定や、予定と違う商品は弾く" do
    line.purchase_order_allocation = create(:purchase_order_allocation, store: line.store)
    expect(error_kinds(line, :purchase_order_allocation)).to include(:wrong_order)
    expect(error_kinds(line, :supplier_item)).to include(:wrong_item)
  end

  it "同じ振り分け予定の2行目は、バリデーションと DB の一意制約の両方で弾く" do
    duplicate = build(:receipt_line, line.slice(:store, :receipt, :purchase_order_allocation))

    expect(error_kinds(duplicate, :purchase_order_allocation_id)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "別の店舗の検品を指すと、DB の複合外部キーで弾く" do
    other = build(:receipt_line, receipt: line.receipt)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
