require "rails_helper"

RSpec.describe SupplierItem, type: :model do
  let(:existing) { create(:supplier_item, is_primary: true) }

  it "同じ商品に仕入先2社を登録でき、初期値は入数 1・単価 0（未設定）" do
    other = create(:supplier_item, store: existing.store, item: existing.item)

    expect(other.reload).to have_attributes(units_per_purchase: 1, unit_price: 0, is_primary: false, lock_version: 0)
  end

  it "同じ仕入先と商品の組は、バリデーションと DB の一意制約の両方で弾く" do
    duplicate = build(:supplier_item, store: existing.store, item: existing.item, supplier: existing.supplier)

    expect(error_kinds(duplicate, :item_id)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "通常の仕入先は商品ごとに1件。2件目はバリデーションと DB の部分一意インデックスの両方で弾く" do
    second = build(:supplier_item, store: existing.store, item: existing.item, is_primary: true)

    expect(error_kinds(second, :is_primary)).to include(:taken)
    expect { second.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "入数 0 はバリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(existing.tap { it.units_per_purchase = 0 }, :units_per_purchase)).to include(:greater_than)
    expect { existing.update_column(:units_per_purchase, 0) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "単価 0 は可（未設定）、マイナスは DB の CHECK で弾く" do
    expect(build(:supplier_item, unit_price: 0)).to be_valid
    expect { existing.update_column(:unit_price, -1) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "仕入単位は単位区分の選択肢だけ。別の店舗の仕入先は DB の複合外部キーで弾く" do
    location_type = create(:stock_location, store: existing.store).location_type
    expect(error_kinds(existing.tap { it.purchase_unit = location_type }, :purchase_unit)).to include(:wrong_code_type)

    other_store = build(:supplier_item, supplier: create(:supplier))
    expect { other_store.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end

  it "単価を変えると人と日時が残り、同じ単価なら前の記録を変えない" do
    first, second = create_list(:staff, 2, store: existing.store)
    existing.tap { it.change_unit_price("120", staff: first) }.save!
    existing.tap { it.change_unit_price("120.00", staff: second) }.save!

    expect(existing.reload).to have_attributes(price_updated_by: first, price_updated_at: be_within(1.minute).of(Time.current))
  end

  it "変えた人を残さずに単価だけを変えると弾く" do
    expect(error_kinds(existing.tap { it.unit_price = 120 }, :unit_price)).to include(:recorder_required)
    expect(error_kinds(existing.tap { it.change_unit_price(130, staff: nil) }, :unit_price)).to include(:recorder_required)
  end

  it "別の店舗のスタッフを単価を変えた人にすると、DB の複合外部キーで弾く" do
    existing.change_unit_price(120, staff: create(:staff))

    expect { existing.save! }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
