# 届いた数が予定より少ないとき、保管場所ごとに入れる数を決める（FR-18）。仕分け画面の下書きに使う。
#
# 本在庫から先に減らし、まだ足りなければ、入れる順の後ろの場所から減らす。どの場所も 0 未満にしない。
# 引数だけで答えが決まる。DB は見ない。
module Receipts
  class DistributeShortage
    # key: 呼ぶ側が場所を見分ける値、planned: 予定数、order: 入れる順、main_stock: 本在庫か
    Slot = Data.define(:key, :planned, :order, :main_stock)

    # { key => 入れる数 } を返す
    def self.call(slots:, received:)
      shortage = slots.sum(&:planned) - received
      raise ArgumentError, "届いた数は 0 から予定の合計まで" if received.negative? || shortage.negative?

      quantities = slots.to_h { [ it.key, it.planned ] }
      in_reducing_order(slots).each do |slot|
        reduced = [ slot.planned, shortage ].min
        quantities[slot.key] -= reduced
        shortage -= reduced
      end
      quantities
    end

    def self.in_reducing_order(slots)
      slots.each_with_index.sort_by { |slot, index| [ slot.main_stock ? 0 : 1, -slot.order, -index ] }.map(&:first)
    end
    private_class_method :in_reducing_order
  end
end
