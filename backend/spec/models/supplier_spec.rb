require "rails_helper"

RSpec.describe Supplier, type: :model do
  it "名前・よみがな・宛名があれば保存でき、発注方法・FAX・電話は空でよい" do
    expect(create(:supplier).reload)
      .to have_attributes(order_method: nil, fax_number: nil, phone_number: nil, active: true, lock_version: 0)
  end

  it "同じ店舗で同じ名前は、バリデーションと DB の一意制約の両方で弾く" do
    existing = create(:supplier, name: "大阪中央水産")
    duplicate = build(:supplier, store: existing.store, name: "大阪中央水産")

    expect(error_kinds(duplicate, :name)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "発注方法は「発注方法」の選択肢だけ。別の店舗の選択肢は DB の複合外部キーで弾く" do
    supplier = create(:supplier)
    unit = create(:code_value, code_type: create(:code_type, store: supplier.store, code: CodeType::UNIT))
    method_type = create(:code_type, code: CodeType::ORDER_METHOD)

    expect(error_kinds(supplier.tap { it.order_method = unit }, :order_method)).to include(:wrong_code_type)
    supplier.order_method = create(:code_value, code_type: method_type)
    expect { supplier.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end

  it "FAX・電話番号は数字・ハイフン・括弧・+ だけ" do
    expect(error_kinds(build(:supplier, fax_number: "06-1234-5678"), :fax_number)).to be_empty
    expect(error_kinds(build(:supplier, phone_number: "電話して"), :phone_number)).to include(:invalid)
  end
end
