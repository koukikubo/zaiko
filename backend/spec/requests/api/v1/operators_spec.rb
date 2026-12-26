require "rails_helper"

RSpec.describe "/api/v1/operator", type: :request do
  let(:staff) { create(:staff) }
  let(:other) { create(:staff, store: staff.store, pin: "0123") }
  let!(:headers) { sign_in(staff) }

  def switch(staff_id: other.id, pin: "0123") = put("/api/v1/operator", params: { staff_id:, pin: }, headers:, as: :json)

  it "PIN で入力担当を切り替える。ログインした人は変わらない" do
    expect(AuditLog).to receive(:write).with("operator_selected", hash_including(staff_id: other.id, login_staff_id: staff.id))
    switch

    expect(response.parsed_body.dig("operator", "id")).to eq other.id
    expect(Session.sole).to have_attributes(staff:, operator: other)
  end

  it "PIN が違う・別の店舗のスタッフなら 422 で、入力担当は変わらない" do
    [ { pin: "9999" }, { staff_id: create(:staff, pin: "0123").id } ].each do |bad|
      switch(**bad)
      expect([ response.status, error_code ]).to eq [ 422, "invalid_pin" ]
    end
    expect(Session.sole.operator).to eq staff
  end

  it "未選択に戻すと操作できない（403 operator_required）。PIN で選び直せる" do
    delete("/api/v1/operator", headers:)
    put("/api/v1/operator/pin", params: { password: "x", pin: "4567" }, headers:, as: :json)
    expect([ response.status, error_code ]).to eq [ 403, "operator_required" ]

    switch
    expect(response.status).to eq 200
  end

  it "自分の PIN を、パスワードを確かめてから決める" do
    set = ->(password, pin) { put("/api/v1/operator/pin", params: { password:, pin: }, headers:, as: :json) }

    set.call("wrong", "4567")
    expect([ response.status, error_code ]).to eq [ 422, "invalid_password" ]
    set.call("correct-horse-battery", "12")
    expect([ response.status, error_code ]).to eq [ 422, "validation_failed" ]
    set.call("correct-horse-battery", "4567")
    expect([ response.status, staff.reload.authenticate_pin("4567") ]).to eq [ 204, staff ]
  end
end
