# マスタの API に共通の決まり。使う側は path・record（manager の店舗の1件）・other（別の店舗の1件）・attributes を決める。
RSpec.shared_examples "マスタの API" do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }
  def body = response.parsed_body.values.first
  def send_as(staff, method, path, params = {}) = public_send(method, path, params:, headers: sign_in(staff), as: :json)

  it "スタッフも一覧を見られるが、登録・変更は 403" do
    [ record, other ]
    sign_in(staff = create(:staff, store:))
    get path
    expect(body.pluck("id")).to include(record.id)
    expect(body.pluck("id")).not_to include(other.id)

    send_as(staff, :post, path, attributes)
    expect(response.status).to eq 403
    send_as(staff, :patch, "#{path}/#{record.id}", active: false)
    expect(response.status).to eq 403
  end

  it "管理者が登録できる。送られた store_id は使わない" do
    send_as(manager, :post, path, attributes.merge(store_id: other.store_id))

    expect(response.status).to eq 201
    expect(record.class.find(body["id"]).store_id).to eq store.id
  end

  it "無効にすると一覧から消え、別の店舗のものは 404" do
    send_as(manager, :patch, "#{path}/#{record.id}", active: false, lock_version: record.try(:lock_version))
    expect(response.status).to eq 200
    expect(AuditEvent.where(event: "updated").last)
      .to have_attributes(subject: record, staff: manager, login_staff: manager, device: be_present, changed_values: include("active" => [ true, false ]))
    get path
    expect(body.pluck("id")).not_to include(record.id)
    get "#{path}?include_inactive=true"
    expect(body.pluck("id")).to include(record.id)

    send_as(manager, :patch, "#{path}/#{other.id}", active: false, lock_version: 0)
    expect(response.status).to eq 404
  end
end
