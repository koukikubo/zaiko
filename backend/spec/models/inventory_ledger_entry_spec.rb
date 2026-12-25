require "rails_helper"

RSpec.describe InventoryLedgerEntry, type: :model do
  let(:entry) { create(:inventory_ledger_entry) }

  # 種類・数量 → 弾かれる項目と、弾く CHECK の名前
  [
    [ "gift", 1, :entry_type, "type_values" ], [ "adjust", 0, :quantity, "quantity_not_zero" ],
    [ "transfer_in", -1, :quantity, "in_is_positive" ], [ "transfer_out", 1, :quantity, "out_is_negative" ],
    [ "receive", 1, :receipt_line, "receive_needs_receipt_line" ],
    [ "nightly_count", -1, :inventory_count_line, "count_needs_count_line" ],
    [ "loss", -1, :reason_code, "needs_reason" ], [ "return", -1, :reason_code, "needs_reason" ],
    [ "adjust", 1, :reason_code, "needs_reason" ], [ "reversal", -1, :reverses_entry, "reversal_pair" ]
  ].each do |entry_type, quantity, attribute, check|
    it "#{entry_type} の #{quantity} は、#{attribute} の決まりでバリデーションと DB の CHECK の両方で弾く" do
      reason_code = create(:code_value, code_type: create(:code_type, store: entry.store)) if attribute != :reason_code
      bad = build(:inventory_ledger_entry, store: entry.store, entry_type:, quantity:, reason_code:)

      expect(error_kinds(bad, attribute)).not_to be_empty
      expect { bad.save!(validate: false) }.to raise_error(ActiveRecord::CheckViolation, /"ledger_#{check}"/)
    end
  end

  it "ロスの理由は「ロス理由」の選択肢だけ" do
    reasons = %w[LOSS_REASON CORRECTION_REASON].map do |code|
      create(:code_value, code_type: create(:code_type, store: entry.store, code:))
    end
    loss, wrong = reasons.map { build(:inventory_ledger_entry, store: entry.store, entry_type: "loss", quantity: -1, reason_code: it) }

    expect(loss).to be_valid
    expect(error_kinds(wrong, :reason_code)).to include(:wrong_code_type)
  end

  it "別の店舗の商品を指すと、DB の複合外部キーで弾く" do
    other = build(:inventory_ledger_entry, item: entry.item)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
