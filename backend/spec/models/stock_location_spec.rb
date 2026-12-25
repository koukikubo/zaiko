require "rails_helper"

RSpec.describe StockLocation, type: :model do
  it "店舗・種類・名前があれば保存でき、初期値は本在庫でなく有効" do
    expect(create(:stock_location).reload).to have_attributes(is_main_stock: false, sort_order: 0, active: true)
  end

  it "同じ店舗で同じ名前は、バリデーションと DB の一意制約の両方で弾く" do
    existing = create(:stock_location, name: "星崎 冷蔵庫")
    duplicate = build(:stock_location, store: existing.store, name: "星崎 冷蔵庫")

    expect(error_kinds(duplicate, :name)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "種類は「保管場所の種類」の選択肢だけ。単位区分などの選択肢は弾く" do
    location = create(:stock_location)
    unit = create(:code_value, code_type: create(:code_type, store: location.store, code: CodeType::UNIT))

    expect(error_kinds(location.tap { it.location_type = unit }, :location_type)).to include(:wrong_code_type)
  end

  it "別の店舗の選択肢を種類にすると、DB の複合外部キーで弾く" do
    location = build(:stock_location, location_type: create(:stock_location).location_type)

    expect { location.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
