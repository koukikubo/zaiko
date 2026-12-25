# 業務日付と届く日の計算（FR-23）。計算はここだけに置き、ほかで計算しない。
# 引数だけで答えが決まる。DB も今の時刻も見ないので、「今」が要るときは呼ぶ側が Time.current を渡す。
module BusinessDate
  module_function

  # 記録した時刻 → 業務日付。店舗の時計で営業日の区切りより前なら、前日の業務とする。
  def at(time, store:)
    raise ArgumentError, "時刻を渡してください: #{time.class}" unless time.acts_like?(:time)

    local = time.in_time_zone(store.time_zone)
    # 0 時からの経過時間ではなく、時計の表示で比べる（夏時間の切り替え日にずれないように）
    before_start = local.strftime("%T") < store.business_day_start.strftime("%T")
    before_start ? local.to_date - 1 : local.to_date
  end

  # 業務日付 → 次の営業日（届く日）。翌日から、定休日でない日まで進める。
  def next_open_day(date, store:)
    (1..7).map { |days| date + days }.find { |day| store.closed_wdays.exclude?(day.wday) } ||
      raise(ArgumentError, "すべての曜日が定休日です")
  end
end
