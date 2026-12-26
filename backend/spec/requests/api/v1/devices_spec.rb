require "rails_helper"

RSpec.describe "/api/v1/devices", type: :request do
  let(:manager) { create(:staff, role: :manager) }

  def register(**changes)
    params = { store_code: manager.store.code, staff_name: manager.name, password: "correct-horse-battery", device_name: "PC" }
    post "/api/v1/devices", params: params.merge(changes), headers: { "Origin" => AuthenticationHelpers::ORIGIN }, as: :json
  end

  it "管理者のパスワードで端末を登録すると、スタッフの一覧が見えるようになる" do
    https!
    register
    expect(response.status).to eq 201
    expect(response.headers["Set-Cookie"]).to match(/\A__Host-zaiko_device=.+; secure; httponly; samesite=lax\z/)

    get "/api/v1/login_staffs"
    expect(response.status).to eq 200
  end

  it "店舗・名前・パスワードの違い、管理者でない人は、どれも 401 で登録されない" do
    staff = create(:staff, store: manager.store)
    [ { store_code: "x" }, { staff_name: "x" }, { password: "x" }, { staff_name: staff.name } ].each do |bad|
      register(**bad)
      expect([ response.status, error_code ]).to eq [ 401, "invalid_credentials" ]
    end
    expect(Device.count).to eq 0
  end

  it "管理者が端末を失効させると、その端末のログインもすぐ消える" do
    lost = Session.start!(device: create(:device, store: manager.store), staff: manager, now: Time.current).device
    headers = sign_in(manager)
    expect(AuditLog).to receive(:write).with("device_revoked", hash_including(login_staff_id: manager.id))
    delete("/api/v1/devices/#{lost.id}", headers:)

    expect(response.status).to eq 204
    expect(Session.where(device: lost)).to be_empty
    get "/api/v1/devices"
    expect(response.parsed_body["devices"].pluck("id")).to eq [ Session.sole.device_id ]
  end

  it "スタッフは 403、別の店舗の端末は 404 で、失効しない" do
    device = create(:device, store: manager.store)
    delete "/api/v1/devices/#{device.id}", headers: sign_in(create(:staff, store: manager.store))
    expect(response.status).to eq 403
    delete "/api/v1/devices/#{device.id}", headers: sign_in(create(:staff, role: :manager))

    expect([ response.status, device.reload.revoked_at ]).to eq [ 404, nil ]
  end
end
