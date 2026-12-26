require "rails_helper"

RSpec.describe Reports::Pdf do
  it "日本語の表を PDF にする。行が多ければページを分け、行がなくても落ちない" do
    render = lambda do |rows|
      section = described_class::Section.new(heading: "冷蔵庫", columns: %w[商品 数], rows:, widths: [ 3, 1 ])
      described_class.render(title: "仕分け表", notes: [ "店舗", "" ], sections: [ section ])
    end
    pages = [ [], [ [ "生ビール樽 <b>20L</b>", 2 ] ] * 100 ].map { render.call(it).scan(%r{/Type /Page\b}).size }

    expect(pages.first).to eq 1
    expect(pages.last).to be > 1
  end

  it "数は、要らない小数を付けずに書く" do
    expect([ BigDecimal("2"), BigDecimal("2.50"), 12, nil ].map { described_class.number(it) }).to eq [ "2", "2.5", "12", "" ]
  end
end
