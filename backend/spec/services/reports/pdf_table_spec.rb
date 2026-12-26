require "rails_helper"

RSpec.describe Reports::PdfTable do
  let(:document) { Prawn::Document.new.tap { it.font(Rails.root.join("lib/fonts/BIZUDGothic-Regular.ttf").to_s, size: 10) } }
  let(:drawn) { [] } # 描いた文字と、紙の下端からの高さ

  before { allow(document).to receive(:draw_text).and_wrap_original { |draw, text, at:| drawn << [ text, at.last ] && draw.call(text, at:) } }

  def draw(rows) = described_class.new(document).draw(header: %w[商品 数], rows:, ratios: [ 3, 1 ])
  def texts = drawn.map(&:first)

  it "ページをまたいだら、見出しの行をもう一度描く。行がなくても落ちない" do
    draw([])
    expect([ document.page_count, texts ]).to eq [ 1, %w[商品 数] ]

    draw([ [ "生ビール樽", 2 ] ] * 100)
    expect(document.page_count).to be > 1
    expect(texts.count("商品")).to eq document.page_count + 1
  end

  it "幅に入らない値は、1文字も落とさずに折り返す。1ページに収まらなければ、次のページへ続ける" do
    name = "醤油（薄口）業務用・国産丸大豆使用・特選" * 200
    draw([ [ name, 2 ] ])

    expect((texts - %w[商品 数 2]).join).to eq name
    expect(document.page_count).to be > 1
    expect(drawn.map(&:last).min).to be_positive
  end
end
