require "rails_helper"

RSpec.describe PurchaseOrder, type: :model do
  let(:order) { create(:purchase_order) }

  it "初期値は下書きで、発行した人と日時は空" do
    expect(order.reload).to have_attributes(status: "draft", issued_by: nil, issued_at: nil, lock_version: 0)
  end

  it "届く日は業務日付より後。同じ日はバリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(order.tap { it.delivery_date = it.business_date }, :delivery_date)).to include(:greater_than)
    expect { order.update_column(:delivery_date, order.business_date) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "決まっていない状態は、バリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(order.tap { it.status = "sent" }, :status)).to include(:inclusion)
    expect { order.update_column(:status, "sent") }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "発行済み・受け取り済みには、発行した人と日時が要る。下書きの取り消しには要らない" do
    %w[issued received].each do |status|
      order.status = status
      expect(error_kinds(order, :issued_by)).to include(:blank)
      expect(error_kinds(order, :issued_at)).to include(:blank)
    end
    expect(order.tap { it.status = "cancelled" }).to be_valid
    expect(build(:purchase_order, :issued)).to be_valid
  end

  it "同じ仕入先・同じ業務日付の2枚目は両方で弾く。1枚目を取り消せば作れる" do
    duplicate = build(:purchase_order, order.slice(:store, :supplier, :business_date))

    expect(error_kinds(duplicate, :business_date)).to include(:taken)
    order.update!(status: "cancelled")
    expect(duplicate.tap(&:save!)).to be_persisted
    expect { order.update_column(:status, "draft") }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "別の店舗の仕入先を指すと、DB の複合外部キーで弾く" do
    other = build(:purchase_order, supplier: order.supplier, business_date: order.business_date + 1)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
