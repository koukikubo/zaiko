require "rails_helper"

RSpec.describe CodeType, type: :model do
  it "店舗・コード・名称があれば保存でき、初期値はシステム用でなく有効" do
    expect(create(:code_type).reload).to have_attributes(system_reserved: false, active: true)
  end

  it "コードは英大文字で始まり、英大文字・数字・_ だけ。外れるとバリデーションと DB の CHECK の両方で弾く" do
    code_type = create(:code_type, code: "UNIT_2")

    expect(error_kinds(code_type.tap { it.code = "unit" }, :code)).to include(:invalid)
    expect { code_type.update_column(:code, "1UNIT") }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "同じ店舗で同じコードは、バリデーションと DB の一意制約の両方で弾く。別の店舗ならよい" do
    existing = create(:code_type, code: "UNIT")
    duplicate = build(:code_type, store: existing.store, code: "UNIT")

    expect(error_kinds(duplicate, :code)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect(build(:code_type, code: "UNIT")).to be_valid
  end

  it "システムで使う基本コードは、コードを変えられない" do
    code_type = create(:code_type, code: "UNIT", system_reserved: true)

    expect(error_kinds(code_type.tap { it.code = "UNIT2" }, :code)).to include(:system_reserved)
    expect(code_type.reload.tap { it.name = "単位" }).to be_valid
  end

  it "システムで使う基本コードは削除できない" do
    code_type = create(:code_type, system_reserved: true)

    expect { code_type.destroy! }.to raise_error(ActiveRecord::RecordNotDestroyed)
    expect(CodeType.exists?(code_type.id)).to be true
  end
end
