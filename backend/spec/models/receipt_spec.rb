require "rails_helper"

RSpec.describe Receipt, type: :model do
  let(:receipt) { create(:receipt) }

  { purchase_order: :purchase_order_id, idempotency_key: :idempotency_key }.each do |attribute, error_key|
    it "同じ #{attribute} の2件目は、バリデーションと DB の一意制約の両方で弾く" do
      duplicate = build(:receipt, receipt.slice(:store, attribute))

      expect(error_kinds(duplicate, error_key)).to include(:taken)
      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  it "発注外の納品（発注書なし）は、何件でも作れる" do
    expect(create_list(:receipt, 2, store: receipt.store, purchase_order: nil)).to all(be_persisted)
  end

  it "完了なら、押した人と完了日時が要る。日時の欠けは DB の CHECK でも弾く" do
    receipt.status = "completed"
    expect(error_kinds(receipt, :completed_by)).to include(:blank)
    expect(error_kinds(receipt, :completed_at)).to include(:blank)
    expect { receipt.update_column(:status, "completed") }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "発注書と違う仕入先は弾く" do
    other = create(:supplier, store: receipt.store)

    expect(error_kinds(receipt.tap { it.supplier = other }, :supplier)).to include(:wrong_supplier)
  end

  it "別の店舗の仕入先を指すと、DB の複合外部キーで弾く" do
    other = build(:receipt, purchase_order: nil, supplier: receipt.supplier)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
