require "rails_helper"

RSpec.describe Session, type: :model do
  let(:device) { create(:device) }
  let(:staff) { create(:staff, store: device.store) }
  let(:now) { Time.zone.parse("2026-12-16 09:00") }
  let(:session) { described_class.start!(device:, staff:, now:) }

  it "ログインした人を、そのまま入力担当にする。期限は16時間後" do
    expect(session).to have_attributes(store: device.store, staff:, operator: staff, expires_at: now + 16.hours)
  end

  it "別の店舗の端末・スタッフ・入力担当は、DB の複合外部キーで弾く" do
    session
    { device: create(:device), staff: create(:staff), operator: create(:staff) }.each do |key, other|
      expect { described_class.transaction(requires_new: true) { session.dup.update!(key => other) } }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
