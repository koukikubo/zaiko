# 帳票を PDF にする。中身は各帳票のクラスが決め、ここは紙の体裁（題名・説明・表・ページ番号）だけを受け持つ。
# HTML を使わないので、入力された文字が命令として解釈されることはない（脅威モデル I6）。
module Reports
  class Pdf
    FONT = Rails.root.join("lib/fonts/BIZUDGothic-Regular.ttf").to_s
    # heading: 表の上に書く名前、columns: 見出しの並び、rows: 値の配列の配列、widths: 列の幅の割合
    Section = Data.define(:heading, :columns, :rows, :widths)

    # 整数なら "2"、小数があれば "2.5" と書く
    def self.number(value) = value.nil? ? "" : value.to_d.to_s("F").delete_suffix(".0")

    def self.document(layout: :portrait, font_size: 11, title: nil)
      Prawn::Document.new(page_size: "A4", page_layout: layout, margin: 36, info: { Title: title }.compact).tap do |document|
        document.font(FONT, size: font_size)
        document.default_kerning(false) # 文字の間を詰める計算を省く（速くするため）
      end
    end

    # PDF の中身（バイト列）を返す。notes: 題名の下に書く行
    def self.render(title:, notes:, sections:, **)
      document = document(title:, **)
      document.text(title, size: 20, align: :center)
      document.move_down(12)
      notes.each { document.text(it.presence || " ", leading: 4) }
      table = PdfTable.new(document)
      sections.each do |section|
        document.move_down(14)
        table.draw(heading: section.heading, header: section.columns, rows: section.rows, ratios: section.widths)
      end
      document.number_pages("<page> / <total>", at: [ document.bounds.right - 60, -10 ], width: 60, align: :right, size: 9)
      document.render
    end
  end
end
