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

  it "ログアウトすると、残っている Cookie でも使えない" do
    headers = sign_in(staff)
    token = cookies[Authentication::SESSION_COOKIE]
    delete("/api/v1/session", headers:)
    expect(response.status).to eq 204
    expect(response.headers["Set-Cookie"]).to include("max-age=0", "secure")

    cookies[Authentication::SESSION_COOKIE] = token
    get "/api/v1/session"
    expect(response.status).to eq 401
  end

  it "オリジンが違う・ない、CSRF トークンが違う書き込みは 403 で、ログアウトされない" do
    headers = sign_in(staff)
    [ { "Origin" => "https://evil.example" }, { "Origin" => nil }, { "X-CSRF-Token" => "wrong" } ].each do |bad|
      delete "/api/v1/session", headers: headers.merge(bad)
      expect([ response.status, error_code ]).to eq [ 403, "forbidden" ]
    end
    expect(Session.count).to eq 1
  end
end
