require "rails_helper"

RSpec.describe "/api/v1/session", type: :request do
  let(:staff) { create(:staff) }

  it "ログイン中の人と入力担当を返す。トークンやパスワードのハッシュは返さない" do
    sign_in(staff)
    get "/api/v1/session"

    person = { "id" => staff.id, "name" => staff.name, "role" => "staff" }
    expect(response.parsed_body).to include("staff" => person, "operator" => person)
    expect(response.body).not_to include("digest")
  end

  it "端末・セッションの Cookie のどちらかがない、または別の端末のものなら 401" do
    get "/api/v1/session"
    expect([ response.status, error_code ]).to eq [ 401, "unauthenticated" ]

    sign_in(staff)
    use_device(create(:device, store: staff.store))
    get "/api/v1/session"
    expect(response.status).to eq 401
  end

  it "スタッフを無効にすると、次の要求から 401" do
    sign_in(staff)
    staff.update!(active: false)
    get "/api/v1/session"

    expect(response.status).to eq 401
  end
end
