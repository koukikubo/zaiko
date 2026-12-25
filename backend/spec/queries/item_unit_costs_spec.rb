require "rails_helper"

RSpec.describe ItemUnitCosts do
  let(:item) { create(:item) }

  def supplier_item(unit_price, **attributes)
    create(:supplier_item, store: item.store, item:, unit_price:, units_per_purchase: 12, **attributes)
  end

  def cost = described_class.call(items: item)[item.id]

  it "通常の仕入先の単価 ÷ 入数を、小数第4位まで出す" do
    supplier_item(1280, is_primary: true)
    supplier_item(2400)

    expect(cost).to eq "106.6667".to_d
  end

  it "通常の仕入先がない・単価が未設定なら、最後に単価を変えた有効な仕入先を使う" do
    supplier_item(0, is_primary: true)
    supplier_item(1200).update_column(:price_updated_at, 2.days.ago)
    supplier_item(2400)
    supplier_item(3600, active: false)

    expect(cost).to eq 200
  end

  it "どこにも単価がなければ 0" do
    expect(cost).to eq 0
  end
end
