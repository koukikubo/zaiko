require "rails_helper"

RSpec.describe Device, type: :model do
  let(:device) { create(:device) }

  it "トークンは作った直後だけ読め、DB にはハッシュだけが残る" do
    expect(device.token.length).to be >= 43 # 256 ビットの乱数
    expect(device.attributes.values).not_to include(device.token)
    expect(described_class.find(device.id).token).to be_nil
  end

  it "トークンから端末を探せる。違う値・空・ハッシュそのものでは見つからない" do
    expect(described_class.find_by_token(device.token)).to eq device
    [ "wrong", "", nil, device.token_digest ].each { expect(described_class.find_by_token(it)).to be_nil }
  end

  it "失効させた端末は usable に入らない" do
    device.update!(revoked_at: Time.current)

    expect(described_class.usable).to be_empty
  end

  it "別の店舗のスタッフを登録者にすると、DB の複合外部キーで弾く" do
    other = build(:device, registered_by: device.registered_by)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
