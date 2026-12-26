# 伝票プルーフリストの出力（FR-24）。中身は ProofList が決める。
module Reports
  class ProofSheet
    COLUMNS = %w[伝票日付 入力日時 伝票 番号 操作 入力者 商品 場所 前 後 単位 理由].freeze
    WIDTHS = [ 2.2, 2.6, 2, 1.2, 1.8, 2, 4.4, 2.2, 1.4, 1.4, 1.2, 2 ].freeze
    BASES = { "business_date" => "伝票日付", "entered_on" => "入力日付" }.freeze

    def initialize(store:, basis:, from:, to:, history:)
      @store = store
      @conditions = "#{BASES.fetch(basis)}　#{from} 〜 #{to}　／　修正履歴　#{history ? "含める" : "含めない"}"
      @filename = "伝票プルーフリスト_#{from}_#{to}"
      @rows = ProofList.new(store:, basis:, from:, to:, history:).rows
    end

    attr_reader :rows, :filename

    def to_pdf
      section = Pdf::Section.new(heading: nil, columns: COLUMNS, rows: table, widths: WIDTHS)
      Pdf.render(title: "伝票プルーフリスト", notes: [ @store.name, @conditions, "#{rows.size} 行" ], sections: [ section ],
                 layout: :landscape, font_size: 8)
    end

    # Excel で文字化けしないよう、先頭に印（BOM）を付ける
    def to_csv = "\uFEFF" + CSV.generate { |csv| [ COLUMNS, *table ].each { |row| csv << row.map { safe(it) } } }

    private

    def table
      rows.map do |row|
        [ row.business_date.to_s, row.entered_at.in_time_zone(@store.time_zone).strftime("%Y-%m-%d %H:%M"), row.slip, row.number,
          row.operation, row.staff, row.item, row.place, *[ row.before, row.after ].map { Pdf.number(it) }, row.unit, row.reason ]
      end
    end

    # 表計算ソフトが式として実行する文字で始まる値は、文字として扱わせる（CSV インジェクション）。負の数はそのまま
    def safe(value) = value.to_s.match?(/\A[=+\-@\t\r]/) && !value.to_s.match?(/\A-[\d.]+\z/) ? "'#{value}" : value
  end
end
