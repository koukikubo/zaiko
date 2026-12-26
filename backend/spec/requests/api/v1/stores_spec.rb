require "rails_helper"

RSpec.describe "/api/v1/store", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }

  def change(params, by: manager) = patch("/api/v1/store", params:, headers: sign_in(by), as: :json)

  it "管理者が営業日の区切り・定休日・小数を変えられる。店舗コードは変わらない" do
    change({ business_day_start: "05:30", closed_wdays: [ 0, 3 ], decimal_places: 1, code: "x", lock_version: 0 })

    expect(response.parsed_body["store"])
      .to include("business_day_start" => "05:30", "closed_wdays" => [ 0, 3 ], "decimal_places" => 1, "lock_version" => 1)
    expect(store.reload.code).not_to eq "x"
    expect(AuditEvent.last).to have_attributes(store:, subject: store, staff: manager, changed_values: include("decimal_places" => [ 2, 1 ]))
  end

  it "7曜日すべてを定休日にすると 422、版が古いと 409、スタッフは 403 で、変わらない" do
    change({ closed_wdays: [ *0..6 ], lock_version: 0 })
    expect([ response.status, error_code ]).to eq [ 422, "validation_failed" ]
    change({ name: "後", lock_version: 5 })
    expect([ response.status, error_code ]).to eq [ 409, "stale_object" ]
    change({ name: "後", lock_version: 0 }, by: create(:staff, store:))
    expect(response.status).to eq 403
    expect(store.reload.lock_version).to eq 0
  end

  it "スタッフも設定を見られる" do
    sign_in(create(:staff, store:))
    get "/api/v1/store"

    expect(response.parsed_body["store"]).to include("business_day_start" => "04:00", "closed_wdays" => [ 0 ])
  end
end
