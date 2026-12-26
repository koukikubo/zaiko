require "rails_helper"

RSpec.describe Session, type: :model do
  let(:device) { create(:device) }
  let(:staff) { create(:staff, store: device.store) }
  let(:now) { Time.zone.parse("2026-12-16 09:00") }
  let(:session) { described_class.start!(device:, staff:, now:) }

  it "ログインした人を、そのまま入力担当にする。期限は16時間後" do
    expect(session).to have_attributes(store: device.store, staff:, operator: staff, expires_at: now + 16.hours)
  end

  it "4時間使わないと切れ、使い続けても16時間で切れる" do
    expect([ session.usable?(now + 4.hours - 1.second), session.usable?(now + 4.hours) ]).to eq [ true, false ]

    session.update!(last_used_at: now + 15.hours)
    expect([ session.usable?(now + 16.hours - 1.second), session.usable?(now + 16.hours) ]).to eq [ true, false ]
  end

  it "スタッフ・端末・店舗のどれかが使えなくなれば、すぐに使えない" do
    expect(session.usable?(now)).to be true
    { staff => { active: false }, device => { revoked_at: now }, device.store => { active: false } }.each do |record, change|
      before = record.attributes.slice(*change.keys.map(&:to_s))
      record.update!(change)
      expect(described_class.find(session.id).usable?(now)).to be false
      record.update!(before)
    end
  end

  it "入力担当は、10分操作がなければ未選択に戻る。操作があれば延びる" do
    session.record_use!(now + 9.minutes)
    expect(session.current_operator(now + 18.minutes)).to eq staff

    session.record_use!(now + 19.minutes)
    expect(session).to have_attributes(operator: nil, operator_active_at: nil, last_used_at: now + 19.minutes)
  end

  it "無効にした入力担当は、操作できない" do
    session.update!(operator: create(:staff, store: device.store, active: false))

    expect(session.current_operator(now)).to be_nil
  end

  it "別の店舗の端末・スタッフ・入力担当は、DB の複合外部キーで弾く" do
    session
    { device: create(:device), staff: create(:staff), operator: create(:staff) }.each do |key, other|
      expect { described_class.transaction(requires_new: true) { session.dup.update!(key => other) } }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
