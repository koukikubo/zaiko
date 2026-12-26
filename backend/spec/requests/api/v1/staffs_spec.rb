require "rails_helper"

RSpec.describe "/api/v1/staffs", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:staff) { create(:staff, store: manager.store) }

  def deactivate(target, by:) = send_as(by, :post, "/#{target.id}/deactivate", lock_version: 0)

  it "管理者がスタッフを無効にすると、その人は次の要求から 401" do
    sign_in(staff)
    cookie_values = [ Authentication::DEVICE_COOKIE, Authentication::SESSION_COOKIE ].index_with { cookies[it] }
    expect(AuditLog).to receive(:write).with("staff_deactivated", hash_including(login_staff_id: manager.id, target_id: staff.id))
    deactivate(staff, by: manager)
    expect(response.status).to eq 200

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

  def send_as(by, method, path, params = {})
    public_send(method, "/api/v1/staffs#{path}", params:, headers: sign_in(by), as: :json)
  end

  it "登録すると役割はスタッフになり、送られた role は使わない。パスワードは返さない" do
    send_as(manager, :post, "", name: "上田", name_kana: "うえだ", password: "long-enough", role: "manager")

    expect(response.parsed_body["staff"]).to include("name" => "上田", "role" => "staff")
    expect(response.body).not_to include("password")
    send_as(manager, :post, "", name: "短い", name_kana: "みじかい", password: "1234567")
    expect(response.status).to eq 422
    send_as(manager, :patch, "/#{staff.id}", name: "改名", role: "manager", active: false, lock_version: 0)
    expect(staff.reload).to have_attributes(name: "改名", role: "staff", active: true)
  end

  it "役割の変更・パスワードの再設定・有効に戻すのは、専用の操作で行う" do
    staff.update_columns(locked_until: 1.hour.from_now, active: false)
    send_as(manager, :post, "/#{staff.id}/reactivate", lock_version: 0)
    send_as(manager, :post, "/#{staff.id}/change_role", role: "manager", lock_version: 1)
    send_as(manager, :post, "/#{staff.id}/reset_password", password: "new-password", lock_version: 2)
    [ {}, { lock_version: 0 } ].zip([ 422, 409 ]) do |version, status|
      send_as(manager, :post, "/#{staff.id}/change_role", role: "staff", **version)
      expect(response.status).to eq status
    end
    expect(staff.reload).to have_attributes(active: true, role: "manager", locked_until: nil)
    expect(staff.authenticate("new-password")).to eq staff
  end

  it "スタッフは、スタッフの一覧も役割の変更も 403" do
    send_as(staff, :get, "")
    expect(response.status).to eq 403
    send_as(staff, :post, "/#{staff.id}/change_role", role: "manager")
    expect([ response.status, staff.reload.role ]).to eq [ 403, "staff" ]
  end
end
