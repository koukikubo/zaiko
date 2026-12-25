require "rails_helper"

RSpec.describe InventoryCount, type: :model do
  let(:count) { create(:inventory_count) }

  it "初期値は下書き" do
    expect(count.reload).to have_attributes(status: "draft", confirmed_at: nil, lock_version: 0)
  end

  it "同じ保管場所・同じ業務日付の2件目は、バリデーションと DB の一意制約の両方で弾く" do
    duplicate = build(:inventory_count, count.slice(:store, :stock_location, :business_date))

    expect(error_kinds(duplicate, :business_date)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "確定なら確定日時が必要で、下書きなら持てない" do
    expect(error_kinds(count.tap { it.status = "confirmed" }, :confirmed_at)).to include(:blank)
    expect(error_kinds(build(:inventory_count, confirmed_at: Time.current), :confirmed_at)).to include(:present)
    expect { count.update_column(:status, "confirmed") }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "決まっていない状態は、バリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(count.tap { it.status = "done" }, :status)).to include(:inclusion)
    expect { count.update_column(:status, "done") }.to raise_error(ActiveRecord::CheckViolation)
  end

  %i[stock_location recorded_by].each do |parent|
    it "別の店舗の #{parent} を指すと、DB の複合外部キーで弾く" do
      other = create(:inventory_count, business_date: Date.new(2026, 12, 14)).public_send(parent)

      expect { build(:inventory_count, parent => other).save!(validate: false) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
