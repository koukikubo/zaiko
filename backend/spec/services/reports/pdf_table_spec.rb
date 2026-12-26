require "rails_helper"

RSpec.describe Reports::PdfTable do
  let(:document) { Prawn::Document.new.tap { it.font(Rails.root.join("lib/fonts/BIZUDGothic-Regular.ttf").to_s, size: 10) } }
  let(:drawn) { [] }

  before { allow(document).to receive(:draw_text).and_wrap_original { |draw, text, **options| drawn << text; draw.call(text, **options) } }

  def draw(rows, ratios: [ 3, 1 ]) = described_class.new(document).draw(header: %w[商品 数], rows:, ratios:)

  it "ページをまたいだら、見出しの行をもう一度描く。行がなくても落ちない" do
    draw([])
    expect([ document.page_count, drawn ]).to eq [ 1, %w[商品 数] ]

    draw([ [ "生ビール樽", 2 ] ] * 100)
    expect(document.page_count).to be > 1
    expect(drawn.count("商品")).to eq document.page_count + 1
  end

  it "列の幅に入らない値は、1文字も落とさずに折り返す" do
    name = "醤油（薄口）業務用・国産丸大豆使用・特選" * 3
    draw([ [ name, 2 ] ])
    lines = drawn - %w[商品 数 2]

    expect(lines.size).to be > 1
    expect(lines.join).to eq name
  end
end
