require "rails_helper"

RSpec.describe InventoryCountLine, type: :model do
  let(:line) { create(:inventory_count_line) }

  it "数えていない残りは NULL のままで、0 とは区別する" do
    expect(line.reload.counted_quantity).to be_nil
    expect(line.tap { it.update!(counted_quantity: 0) }.reload.counted_quantity).to eq 0
  end

  it "残りのマイナスは、バリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(line.tap { it.counted_quantity = -1 }, :counted_quantity)).to include(:greater_than_or_equal_to)
    expect { line.update_column(:counted_quantity, -1) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "帳簿の数はマイナスでもよい（記録の漏れで起こりうる）" do
    expect(build(:inventory_count_line, book_quantity: "-1.5")).to be_valid
  end

  it "同じ在庫チェックに同じ商品の2行目は、バリデーションと DB の一意制約の両方で弾く" do
    duplicate = build(:inventory_count_line, line.slice(:store, :inventory_count, :stock_location_item))

    expect(error_kinds(duplicate, :stock_location_item_id)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "数えた場所と違う場所の商品は弾く" do
    elsewhere = create(:stock_location_item, store: line.store)

    expect(error_kinds(line.tap { it.stock_location_item = elsewhere }, :stock_location_item)).to include(:wrong_location)
  end

  it "別の店舗の在庫チェックを指すと、DB の複合外部キーで弾く" do
    other = build(:inventory_count_line, inventory_count: line.inventory_count)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
