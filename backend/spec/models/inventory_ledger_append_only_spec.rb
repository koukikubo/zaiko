require "rails_helper"

RSpec.describe InventoryLedgerEntry, "追記のみ・二重計上の防止", type: :model do
  let(:entry) { create(:inventory_ledger_entry) }
  let(:reason) do
    create(:code_value, code_type: create(:code_type, store: entry.store, code: CodeType::CORRECTION_REASON))
  end

  it "記録した行は、モデルから変更も削除もできない" do
    expect { entry.update!(quantity: 9) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect { entry.destroy! }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end

  it "モデルを通さない UPDATE も、DB のトリガーが弾く" do
    expect { described_class.where(id: entry.id).update_all(quantity: 9) }
      .to raise_error(ActiveRecord::StatementInvalid, /append-only/)
  end

  it "モデルを通さない DELETE も、DB のトリガーが弾く" do
    expect { described_class.where(id: entry.id).delete_all }
      .to raise_error(ActiveRecord::StatementInvalid, /append-only/)
  end

  def record(**attributes) = create(:inventory_ledger_entry, store: entry.store, **attributes)

  it "同じ行を2回打ち消せない" do
    reversal = { entry_type: "reversal", quantity: -10, reverses_entry: entry, reason_code: reason }
    record(**reversal)

    expect { record(**reversal) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "同じ検品の明細から仕入を2回記録できないが、訂正（adjust）は足せる" do
    receipt_line = create(:receipt_line, store: entry.store)
    record(entry_type: "receive", receipt_line:)

    expect(record(entry_type: "adjust", receipt_line:, reason_code: reason)).to be_persisted
    expect { record(entry_type: "receive", receipt_line:) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "同じ在庫チェックの明細から2回記録できない" do
    inventory_count_line = create(:inventory_count_line, store: entry.store)
    record(entry_type: "nightly_count", quantity: -1, inventory_count_line:)

    expect { record(entry_type: "nightly_count", quantity: -1, inventory_count_line:) }
      .to raise_error(ActiveRecord::RecordNotUnique)
  end
end
