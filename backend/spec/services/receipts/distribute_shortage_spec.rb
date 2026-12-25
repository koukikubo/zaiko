require "rails_helper"

RSpec.describe Receipts::DistributeShortage do
  def slot(key, planned, order: 0, main_stock: false)
    described_class::Slot.new(key:, planned: BigDecimal(planned), order:, main_stock:)
  end

  # 入れる順は 手元(1) → 厨房(2) → 本在庫(3)
  let(:slots) { [ slot(:hand, 4, order: 1), slot(:kitchen, 6, order: 2), slot(:main, 10, order: 3, main_stock: true) ] }

  {
    20 => { hand: 4, kitchen: 6, main: 10 },   # 予定どおり
    15 => { hand: 4, kitchen: 6, main: 5 },    # 本在庫だけで足りる
    7 => { hand: 4, kitchen: 3, main: 0 },     # 本在庫で足りず、入れる順の後ろから減らす
    2 => { hand: 2, kitchen: 0, main: 0 },
    0 => { hand: 0, kitchen: 0, main: 0 }      # 全部届かない
  }.each do |received, expected|
    it "予定 20 のうち #{received} 届いたら #{expected}" do
      expect(described_class.call(slots:, received:)).to eq expected
    end
  end

  it "本在庫の入れる順が先でも、本在庫から先に減らす" do
    slots = [ slot(:main, 5, order: 1, main_stock: true), slot(:kitchen, 5, order: 2) ]

    expect(described_class.call(slots:, received: 7)).to eq(main: 2, kitchen: 5)
  end

  it "本在庫がない商品は、入れる順の後ろから減らす。同じ順なら一覧の後ろから" do
    slots = [ slot(:a, 5), slot(:b, 5), slot(:c, "1.5", order: 1) ]

    expect(described_class.call(slots:, received: "7.5".to_d)).to eq(a: 5, b: 2.5, c: 0)
  end

  it "予定より多い数とマイナスは、減らし方が決まらないので例外にする" do
    expect { described_class.call(slots:, received: 21) }.to raise_error(ArgumentError)
    expect { described_class.call(slots:, received: -1) }.to raise_error(ArgumentError)
  end
end
