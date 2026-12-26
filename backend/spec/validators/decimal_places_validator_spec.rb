require "rails_helper"

RSpec.describe DecimalPlacesValidator do
  let(:store) { create(:store, decimal_places: 2) }
  let(:placement) { create(:stock_location_item, store:) }
  let(:unit) { placement.item.base_unit }

  def errors_for(quantity)
    placement.par_quantity = quantity
    placement.validate
    placement.errors.details[:par_quantity].pluck(:error)
  end

  it "単位に決まりがなければ店舗の桁まで。末尾の 0 は数えない" do
    expect([ errors_for("1.25"), errors_for("1.2500"), errors_for(1.25) ]).to all(be_empty)
    expect([ errors_for("1.251"), errors_for(1.251) ]).to all(eq([ :too_many_decimals ]))
  end

  it "単位の決まりがあれば、店舗の設定より優先する" do
    unit.update!(decimal_places: 0)
    expect(errors_for("1.5")).to eq [ :too_many_decimals ]

    store.update!(decimal_enabled: false)
    unit.update!(decimal_places: 3)
    expect(errors_for("1.251")).to be_empty
  end

  it "店舗で小数を使わないなら、整数だけ" do
    store.update!(decimal_enabled: false)

    expect([ errors_for("1"), errors_for("1.5") ]).to eq [ [], [ :too_many_decimals ] ]
  end

  it "丸めると保存済みの値と同じになる入力も、桁が多ければ弾く" do
    placement.update!(par_quantity: "1.23")

    expect(errors_for("1.2301")).to eq [ :too_many_decimals ]
  end

  it "数でない値は、例外にせず弾く" do
    %w[NaN Infinity x].each do |text|
      placement.par_quantity = text
      expect(placement).not_to be_valid
    end
  end

  it "設定を後から変えても、数を変えなければ保存できる" do
    placement.update!(par_quantity: "1.25")
    unit.update!(decimal_places: 0)

    expect(StockLocationItem.find(placement.id).update(allocation_order: 1)).to be true
  end
end
