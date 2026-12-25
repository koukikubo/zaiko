require "rails_helper"

RSpec.describe Item, type: :model do
  it "必要な項目があれば保存でき、初期値は重点品目でなく有効" do
    expect(create(:item).reload).to have_attributes(key_item: false, active: true, lock_version: 0)
  end

  it "商品コードは数字5桁で 00000 以外。外れるとバリデーションと DB の CHECK の両方で弾く" do
    item = create(:item)

    expect(error_kinds(item.tap { it.code = "00000" }, :code)).to include(:invalid)
    expect { item.update_column(:code, "A0001") }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "同じ店舗で同じ商品コードは、バリデーションと DB の一意制約の両方で弾く" do
    existing = create(:item, code: "00001")
    duplicate = build(:item, store: existing.store, code: "00001")

    expect(error_kinds(duplicate, :code)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "在庫単位は単位区分の選択肢だけ" do
    item = create(:item)
    location_type = create(:stock_location, store: item.store).location_type

    expect(error_kinds(item.tap { it.base_unit = location_type }, :base_unit)).to include(:wrong_code_type)
  end

  it "別の店舗のカテゴリを指すと、DB の複合外部キーで弾く" do
    item = build(:item, item_category: create(:item_category))

    expect { item.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
