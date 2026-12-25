require "rails_helper"

RSpec.describe Store, type: :model do
  it "DB の初期値が入り、営業日の区切りはタイムゾーンでずれない" do
    store = create(:store).reload

    expect(store).to have_attributes(time_zone: "Asia/Tokyo", closed_wdays: [ 0 ], decimal_enabled: true,
                                     decimal_places: 2, active: true, lock_version: 0)
    expect(store.business_day_start.strftime("%H:%M")).to eq "04:00"
    expect(create(:store, business_day_start: "05:30").reload.business_day_start.strftime("%H:%M")).to eq "05:30"
  end

  it "店舗コードの重複は、バリデーションと DB の一意制約の両方で弾く" do
    create(:store, code: "A01")

    expect(error_kinds(build(:store, code: "A01"), :code)).to include(:taken)
    expect { build(:store, code: "A01").save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "小数の桁は 0〜3 だけ。4 はバリデーションと DB の CHECK の両方で弾く" do
    store = create(:store, decimal_places: 3)

    expect(error_kinds(store.tap { it.decimal_places = 4 }, :decimal_places)).to include(:in)
    expect { store.update_column(:decimal_places, 4) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "定休日は 0〜6 の配列（なしも可）。7 はバリデーションと DB の CHECK の両方で弾く" do
    store = create(:store, closed_wdays: [])
    expect(build(:store, closed_wdays: [ 0, 6 ])).to be_valid

    expect(error_kinds(store.tap { it.closed_wdays = [ 7 ] }, :closed_wdays)).to include(:inclusion)
    expect { store.update_column(:closed_wdays, [ 7 ]) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "すべての曜日を定休日にすると、バリデーションと DB の CHECK の両方で弾く（届く日が決まらない）" do
    store = create(:store, closed_wdays: (0..5).to_a)

    expect(error_kinds(store.tap { it.closed_wdays = (0..6).to_a }, :closed_wdays)).to include(:all_closed)
    expect { store.update_column(:closed_wdays, (0..6).to_a) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "存在しないタイムゾーンは弾く" do
    expect(error_kinds(build(:store, time_zone: "Mars/Base"), :time_zone)).to include(:inclusion)
  end
end
