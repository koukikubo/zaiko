require "rails_helper"

RSpec.describe StockLocationItem, type: :model do
  it "商品と場所があれば保存でき、初期値は定数 0・入れる順 0・有効" do
    expect(create(:stock_location_item).reload)
      .to have_attributes(par_quantity: 0, allocation_order: 0, active: true, lock_version: 0)
  end

  it "定数は 0 以上。マイナスはバリデーションと DB の CHECK の両方で弾く" do
    placement = create(:stock_location_item, par_quantity: "1.250")

    expect(error_kinds(placement.tap { it.par_quantity = -1 }, :par_quantity)).to include(:greater_than_or_equal_to)
    expect { placement.update_column(:par_quantity, -1) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "同じ商品を同じ場所に2回登録すると、バリデーションと DB の一意制約の両方で弾く" do
    existing = create(:stock_location_item)
    duplicate = build(:stock_location_item, store: existing.store, item: existing.item,
                                            stock_location: existing.stock_location)

    expect(error_kinds(duplicate, :item_id)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "別の店舗の保管場所を指すと、DB の複合外部キーで弾く" do
    placement = build(:stock_location_item, stock_location: create(:stock_location))

    expect { placement.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
