require "rails_helper"

RSpec.describe "POST /api/v1/staffs/:id/deactivate", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:staff) { create(:staff, store: manager.store) }

  def deactivate(target, by:) = post("/api/v1/staffs/#{target.id}/deactivate", headers: sign_in(by))

  it "管理者がスタッフを無効にすると、その人は次の要求から 401" do
    sign_in(staff)
    cookie_values = [ Authentication::DEVICE_COOKIE, Authentication::SESSION_COOKIE ].index_with { cookies[it] }
    expect(AuditLog).to receive(:write).with("staff_deactivated", hash_including(login_staff_id: manager.id, target_id: staff.id))
    deactivate(staff, by: manager)
    expect(response.status).to eq 204

    cookie_values.each { |name, value| cookies[name] = value }
    get "/api/v1/session"
    expect(response.status).to eq 401
  end

  it "スタッフは 403、別の店舗のスタッフは 404、自分自身は 409" do
    deactivate(manager, by: staff)
    expect(response.status).to eq 403
    deactivate(create(:staff), by: manager)
    expect(response.status).to eq 404
    deactivate(manager, by: manager)
    expect([ response.status, error_code ]).to eq [ 409, "conflict" ]
  end
end
