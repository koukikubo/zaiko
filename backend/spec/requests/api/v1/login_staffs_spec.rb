require "rails_helper"

RSpec.describe "GET /api/v1/login_staffs", type: :request do
  let(:device) { create(:device, registered_by: manager, store: manager.store) }
  let(:manager) { create(:staff, name: "浅井", name_kana: "あさい") }

  it "登録した端末に、その店舗の有効なスタッフの ID と名前だけを、よみがなの順で返す" do
    second = create(:staff, store: manager.store, name: "上田", name_kana: "うえだ")
    create(:staff, store: manager.store, active: false)
    create(:staff) # 別の店舗
    use_device(device)
    get "/api/v1/login_staffs"

    expect(response.parsed_body).to eq("staffs" => [ manager, second ].map { { "id" => it.id, "name" => it.name } })
  end

  it "登録していない端末・失効させた端末には 401" do
    get "/api/v1/login_staffs"
    expect([ response.status, error_code ]).to eq [ 401, "unauthenticated" ]
    use_device(device).update!(revoked_at: Time.current)
    get "/api/v1/login_staffs"
    expect(response.status).to eq 401
  end

  it "無効な店舗の端末には 401" do
    use_device(device).store.update!(active: false)
    get "/api/v1/login_staffs"

    expect(response.status).to eq 401
  end

  it "誰ができるかを宣言していない操作は 403（初期値は拒否）" do
    use_device(device)
    allow_any_instance_of(Api::V1::LoginStaffsController).to receive(:access_levels).and_return({})
    get "/api/v1/login_staffs"

    expect([ response.status, error_code ]).to eq [ 403, "forbidden" ]
  end
end
