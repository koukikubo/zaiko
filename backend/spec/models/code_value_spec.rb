require "rails_helper"

RSpec.describe CodeValue, type: :model do
  let(:code_type) { create(:code_type) }

  it "選択肢コードは数字5桁で 00000 以外。外れるとバリデーションと DB の CHECK の両方で弾く" do
    value = create(:code_value, code_type:, code: "00001")

    %w[00000 0001 A0001].each { |code| expect(error_kinds(value.tap { it.code = code }, :code)).to include(:invalid) }
    expect { value.update_column(:code, "00000") }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "同じ基本コードで同じ選択肢コードは、バリデーションと DB の一意制約の両方で弾く" do
    create(:code_value, code_type:, code: "00001")
    duplicate = build(:code_value, code_type:, code: "00001")

    expect(error_kinds(duplicate, :code)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect(build(:code_value, code: "00001")).to be_valid
  end

  it "プログラム用の名前は基本コードの中で一意。空ならいくつあってもよい" do
    create(:code_value, code_type:, system_key: "live_tank")
    create(:code_value, code_type:, system_key: nil)

    expect(error_kinds(build(:code_value, code_type:, system_key: "live_tank"), :system_key)).to include(:taken)
    expect(build(:code_value, code_type:, system_key: nil)).to be_valid
  end

  it "孫の親は同じ基本コードの選択肢で、孫の下に孫は作れない" do
    child = create(:code_value, code_type:)
    grandchild = create(:code_value, code_type:, parent: child)

    expect(error_kinds(build(:code_value, parent: child), :parent)).to include(:invalid)
    expect(error_kinds(build(:code_value, code_type:, parent: grandchild), :parent)).to include(:too_deep)
  end

  it "子を持つ選択肢は孫にできず、基本コードは後から変えられない" do
    parent = create(:code_value, code_type:)
    create(:code_value, code_type:, parent:)
    other_root = create(:code_value, code_type:)

    expect(error_kinds(parent.tap { it.parent = other_root }, :parent)).to include(:too_deep)
    expect(error_kinds(other_root.tap { it.code_type = create(:code_type) }, :code_type)).to include(:immutable)
  end

  it "別の店舗の基本コードを指すと、DB の複合外部キーで弾く" do
    other_store_value = build(:code_value, code_type:, store: create(:store))

    expect { other_store_value.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end

  it "小数の桁は空（店舗の既定）か 0〜3。4 は DB の CHECK で弾く" do
    value = create(:code_value, code_type:, decimal_places: nil)

    expect { value.update_column(:decimal_places, 4) }.to raise_error(ActiveRecord::CheckViolation)
  end
end
