require "rails_helper"

RSpec.describe "POST /api/v1/session", type: :request do
  let(:staff) { create(:staff) }
  let!(:device) { use_device(create(:device, store: staff.store)) }

  before { ActionController::Base.cache_store.clear }

  def login(staff_id: staff.id, password: "correct-horse-battery")
    post "/api/v1/session", params: { staff_id:, password: }, headers: { "Origin" => AuthenticationHelpers::ORIGIN }, as: :json
  end

  it "ログインでき、Cookie は JavaScript・HTTP・他のサイトから使えない形で渡す" do
    https!
    login
    expect(response.status).to eq 201
    expect(response.headers["Set-Cookie"]).to match(/\A__Host-zaiko_session=.+; path=\/; secure; httponly; samesite=lax\z/)

    get "/api/v1/session"
    expect(response.parsed_body.dig("operator", "id")).to eq staff.id
  end

  it "ログインし直すと、前のセッションは使えなくなる" do
    sign_in(staff, device:)
    old = Session.sole
    login

    expect(Session.sole.token_digest).not_to eq old.token_digest
  end

  it "いない・別の店舗・違うパスワードは、どれも同じ 401" do
    bodies = [ { staff_id: 0 }, { staff_id: create(:staff).id }, { password: "wrong" } ].map do |bad|
      login(**bad)
      expect(response.status).to eq 401
      response.body
    end

    expect(bodies.uniq.size).to eq 1
    expect(Session.count).to eq 0
  end

  it "成功・失敗を、ログと操作の記録に残す。パスワードは残さない" do
    lines = []
    allow(Rails.logger).to receive(:info) { |line| lines << line }
    [ "correct-horse-battery", "wrong" ].each { login(password: it) }

    expect(lines.grep(/audit/)).to match [ /"login".*"staff_id":#{staff.id}/, /"login_failed".*"staff_id":#{staff.id}/ ]
    expect(lines.join).not_to include("correct-horse-battery")
    expect(AuditEvent.last(2)).to match [ have_attributes(event: "login", staff:, device: be_present), have_attributes(event: "login_failed", staff:) ]
  end

  it "同じ端末から20回を超えると 429" do
    20.times { login(staff_id: 0) }
    expect(response.status).to eq 401
    login

    expect([ response.status, error_code ]).to eq [ 429, "rate_limited" ]
  end
end
