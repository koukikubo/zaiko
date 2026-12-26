# PDF の中に表を1つ描く。ページをまたぐときは、次のページでも見出しの行から始める。
# prawn-table は日本語の幅の計算が遅く、1か月分の帳票（約9,000行）に1分以上かかるので、自前で描く。
module Reports
  class PdfTable
    PADDING = 4

    def initialize(document)
      @document = document
      @size = document.font_size
      @char_widths = Hash.new { |widths, char| widths[char] = document.width_of(char) }
      @wrapped = Hash.new { |done, key| done[key] = wrap_text(*key) } # 同じ値が何度も出るので、覚えておく
    end

    # header: 見出しの並び、rows: 値の配列の配列、ratios: 列の幅の割合、heading: 表の上に書く名前
    def draw(header:, rows:, ratios:, heading: nil)
      columns = ratios.map { it * @document.bounds.width / ratios.sum }
      top = wrap(header, columns)
      # 見出しだけがページの終わりに残らないよう、1行目まで入らなければ次のページから始める
      needed = [ top, *rows.first(1).map { pieces(wrap(it, columns), top).first } ].sum { height(it) } + (@size * 3)
      @document.start_new_page if @document.cursor < needed
      @document.text(heading, size: @size + 2, leading: 4) if heading
      draw_row(top, columns, fill: true)
      rows.lazy.flat_map { pieces(wrap(it, columns), top) }.each do |cells|
        if @document.cursor < height(cells)
          @document.start_new_page
          draw_row(top, columns, fill: true)
        end
        draw_row(cells, columns)
      end
    end

    private

    def draw_row(cells, columns, fill: false)
      top, height = @document.cursor, height(cells)
      if fill
        @document.fill_color("E6E6E6")
        @document.fill_rectangle([ 0, top ], columns.sum, height)
        @document.fill_color("000000")
      end
      lefts = columns.each_index.map { columns.first(it).sum }
      cells.zip(lefts) do |lines, x|
        lines.each_with_index { |line, i| draw_line(line, x + PADDING, top - PADDING - @size - (i * line_height)) }
      end
      # 枠線は、行ごとにまとめて引く（1マスずつ引くと遅い）
      @document.stroke { columns.zip(lefts) { |width, x| @document.rectangle([ x, top ], width, height) } }
      @document.move_down(height)
    end

    def draw_line(line, x, y) = line.empty? || @document.draw_text(line, at: [ x, y ])
    def line_height = @size * 1.25
    def height(cells) = (cells.map(&:size).max * line_height) + (PADDING * 2)

    # 1ページに収まらないほど長い行は、ページごとに切り分ける
    def pieces(cells, top)
      limit = ((@document.bounds.height - height(top) - (PADDING * 2)) / line_height).floor
      (0...cells.map(&:size).max).step(limit).map { |from| cells.map { it[from, limit] || [ "" ] } }
    end

    def wrap(row, columns) = row.zip(columns).map { |value, width| @wrapped[[ value.to_s, width - (PADDING * 2) ]] }

    # 値を、幅に入る行に分ける。日本語は単語の区切りがないので、1文字ずつ詰め、あふれた文字から次の行にする
    def wrap_text(text, limit)
      used = 0
      lines = text.gsub(/\s+/, " ").each_char.slice_before do |char|
        used += @char_widths[char]
        used = @char_widths[char] if used > limit
      end
      lines.map(&:join).presence || [ "" ]
    end
  end
end
