require "rails_helper"

RSpec.describe PurchaseOrders::CalculateItem do
  # 場所 => [定数, 残り]。揚場 → 焼き場 → 本在庫 の順に入れる
  def calculate(units, places)
    slots = places.map do |key, (par, remaining)|
      described_class::Slot.new(key:, par:, remaining:, order: %i[fry grill main].index(key), main_stock: key == :main)
    end
    result = described_class.call(slots:, units_per_purchase: units)
    expect(result.allocations.sum(&:planned)).to eq result.quantity * units
    [ result.quantity, result.allocations.to_h { [ it.key, it.planned ] } ]
  end

  {
    "不足を入数で割って切り上げる" => [ 12, { main: [ 10, 4 ] }, 1, { main: 12 } ],
    "ちょうど割り切れるときは、余分に頼まない" => [ 12, { main: [ 24, 0 ] }, 2, { main: 24 } ],
    "本在庫の余りで埋まるなら発注しない" => [ 1, { fry: [ 3, 0 ], main: [ 5, 10 ] }, 0, {} ],
    "本在庫の余りで一部が埋まる" => [ 1, { fry: [ 5, 0 ], main: [ 5, 8 ] }, 2, { fry: 2 } ],
    "入れる順に配る" => [ 6, { grill: [ 4, 0 ], fry: [ 4, 0 ], main: [ 0, 2 ] }, 1, { fry: 4, grill: 2 } ],
    "本在庫の不足も頼む" => [ 1, { fry: [ 2, 0 ], main: [ 5, 0 ] }, 7, { fry: 2, main: 5 } ],
    "切り上げの端数は本在庫へ" => [ 12, { fry: [ 13, 0 ], main: [ 0, 0 ] }, 2, { fry: 13, main: 11 } ],
    "本在庫がなければ、端数は入れる順が最初の場所へ" => [ 12, { grill: [ 3, 0 ], fry: [ 2, 2 ] }, 1, { grill: 3, fry: 9 } ],
    "小数の数量も誤差なく計算する" => [ "0.3".to_d, { main: [ "0.9".to_d, 0 ] }, 3, { main: "0.9".to_d } ]
  }.each do |name, (units, places, quantity, planned)|
    it(name) { expect(calculate(units, places)).to eq [ quantity, planned ] }
  end

  it "数えていない場所は定数ぶんの不足とみなし、印を付ける" do
    slots = [ [ :fry, nil ], [ :grill, 0 ] ].map do |key, remaining|
      described_class::Slot.new(key:, par: 4, remaining:, order: 0, main_stock: false)
    end

    expect(described_class.call(slots:, units_per_purchase: 1)).to have_attributes(
      quantity: 8, allocations: [ have_attributes(key: :fry, planned: 4, from_unchecked: true),
                                  have_attributes(key: :grill, planned: 4, from_unchecked: false) ]
    )
  end
end
