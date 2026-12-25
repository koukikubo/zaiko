require "rails_helper"

RSpec.describe PurchaseOrderAllocation, type: :model do
  let(:allocation) { create(:purchase_order_allocation) }

  it "予定数 0 は、バリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(allocation.tap { it.planned_quantity = 0 }, :planned_quantity)).to include(:greater_than)
    expect { allocation.update_column(:planned_quantity, 0) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "1つの発注明細を複数の場所に分けられるが、同じ場所の2行目は両方で弾く" do
    line = allocation.purchase_order_line
    elsewhere = create(:stock_location_item, store: line.store, item: line.supplier_item.item)
    duplicate = build(:purchase_order_allocation, allocation.slice(:store, :purchase_order_line, :stock_location_item))

    expect(create(:purchase_order_allocation, store: line.store, purchase_order_line: line,
                                              stock_location_item: elsewhere)).to be_persisted
    expect(error_kinds(duplicate, :stock_location_item_id)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "発注した商品と違う商品の置き場所は弾く" do
    other = create(:stock_location_item, store: allocation.store)

    expect(error_kinds(allocation.tap { it.stock_location_item = other }, :stock_location_item)).to include(:wrong_item)
  end

  it "別の店舗の発注明細を指すと、DB の複合外部キーで弾く" do
    other = build(:purchase_order_allocation, purchase_order_line: allocation.purchase_order_line)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
