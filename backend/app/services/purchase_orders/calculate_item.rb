# 1つの商品の発注数と、届いた物の振り分け予定を計算する（FR-17）。
#
# 1. 商品ごとの不足 ＝ 定数の合計 − 残りの合計（本在庫の余りで埋まる分は発注しない）
# 2. 発注数 ＝ 不足 ÷ 入数 の切り上げ。届く数 ＝ 発注数 × 入数
# 3. 届く数を、本在庫以外の場所の不足へ、入れる順に配る
# 4. 残り（本在庫の不足・切り上げの端数）は本在庫へ。本在庫がない商品は、入れる順が最初の場所へ
#
# 予定の合計は、必ず届く数と同じになる。引数だけで答えが決まる。DB は見ない。
module PurchaseOrders
  class CalculateItem
    # key: 呼ぶ側が場所を見分ける値、par: 定数、remaining: 残り（数えていなければ nil ＝ 定数ぶん不足とみなす）
    Slot = Data.define(:key, :par, :remaining, :order, :main_stock) do
      def shortage = [ par - (remaining || 0), 0 ].max
    end
    Allocation = Data.define(:key, :planned, :from_unchecked)
    Result = Data.define(:quantity, :allocations)

    def self.call(slots:, units_per_purchase:)
      shortage = slots.sum(&:par) - slots.sum { it.remaining || 0 }
      quantity = shortage.positive? ? (shortage.to_d / units_per_purchase).ceil : 0

      planned = distribute(slots.sort_by.with_index { |slot, index| [ slot.order, index ] }, quantity * units_per_purchase)
      allocations = slots.select { planned[it.key].positive? }
                         .map { Allocation.new(key: it.key, planned: planned[it.key], from_unchecked: it.remaining.nil?) }
      Result.new(quantity:, allocations:)
    end

    # { key => 予定数 } を返す。slots は入れる順に並んでいること
    def self.distribute(slots, delivered)
      main, others = slots.partition(&:main_stock)
      planned = Hash.new(0)
      others.each do |slot|
        planned[slot.key] = [ slot.shortage, delivered ].min
        delivered -= planned[slot.key]
      end
      planned[(main + others).first.key] += delivered if delivered.positive?
      planned
    end
    private_class_method :distribute
  end
end
