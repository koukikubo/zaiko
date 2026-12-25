require "rails_helper"

RSpec.describe ItemCategory, type: :model do
  let(:large) { create(:item_category) }
  let(:middle) { create(:item_category, parent: large) }
  let(:small) { create(:item_category, parent: middle) }

  it "大・中・小の3段を作れ、階層は親から決まる" do
    expect([ large, middle, small ].map(&:depth)).to eq [ 1, 2, 3 ]
  end

  it "4段目は、バリデーションと DB の CHECK の両方で弾く" do
    expect(error_kinds(build(:item_category, parent: small), :depth)).to include(:in)
    expect { small.update_column(:depth, 4) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "中分類なのに親がないと、DB の CHECK で弾く" do
    expect { middle.update_column(:parent_id, nil) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "自分を親にすることと、子を持つカテゴリを動かすこと（循環のもと）は弾く" do
    small # 中分類に子を持たせる
    another_large = create(:item_category, store: large.store)

    expect(error_kinds(large.tap { it.parent = large }, :parent)).to include(:invalid)
    expect(error_kinds(middle.tap { it.parent = another_large }, :parent)).to include(:has_children)
    expect(error_kinds(middle.tap { it.parent = nil }, :parent)).to include(:has_children)
  end

  it "別の店舗のカテゴリを親にすると、バリデーションと DB の複合外部キーの両方で弾く" do
    other = build(:item_category, parent: large, store: create(:store))

    expect(error_kinds(other, :parent)).to include(:invalid)
    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end

  it "同じ親の下の同じ名前は弾く。大分類どうしも DB の一意制約で比べる" do
    create(:item_category, store: large.store, name: "魚")
    duplicate = build(:item_category, store: large.store, name: "魚")

    expect(error_kinds(duplicate, :name)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect(build(:item_category, parent: large, name: "魚")).to be_valid
  end
end
