require "rails_helper"

RSpec.describe PurchaseOrderLine, type: :model do
  let(:line) { create(:purchase_order_line) }

  it "発注数 0 は、バリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(line.tap { it.quantity = 0 }, :quantity)).to include(:greater_than)
    expect { line.update_column(:quantity, 0) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "控えは、マスタの商品名を後で変えても変わらない" do
    line.supplier_item.item.update!(name: "新しい名前")

    expect(line.reload).to have_attributes(item_name_snapshot: "生ビール樽", purchase_unit_name_snapshot: "ケース")
  end

  it "同じ発注書に同じ商品の2行目は、バリデーションと DB の一意制約の両方で弾く" do
    duplicate = build(:purchase_order_line, line.slice(:store, :purchase_order, :supplier_item))

    expect(error_kinds(duplicate, :supplier_item_id)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "発注書の仕入先と違う仕入先の商品は弾く" do
    other = create(:supplier_item, store: line.store)

    expect(error_kinds(line.tap { it.supplier_item = other }, :supplier_item)).to include(:wrong_supplier)
  end

  it "別の店舗の発注書を指すと、DB の複合外部キーで弾く" do
    other = build(:purchase_order_line, purchase_order: line.purchase_order)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
