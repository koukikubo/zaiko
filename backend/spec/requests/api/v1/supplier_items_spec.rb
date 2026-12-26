require "rails_helper"

RSpec.describe "/api/v1/supplier_items", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }
  let(:record) { create(:supplier_item, store:, is_primary: true) }

  def change(record, params, action = nil)
    public_send(action ? :post : :patch, [ "/api/v1/supplier_items/#{record.id}", action ].compact.join("/"),
                params: { lock_version: record.lock_version, **params }, headers: sign_in(manager), as: :json)
  end

  it_behaves_like "マスタの API" do
    let(:path) { "/api/v1/supplier_items" }
    let(:other) { create(:supplier_item) }
    let(:attributes) do
      { supplier_id: create(:supplier, store:).id, units_per_purchase: "12", unit_price: "1280",
        **record.slice(:item_id, :purchase_unit_code_id) }
    end
  end

  it "単価を変えると、変えた人と日時が残る。金額は文字列で返す" do
    change(record, { unit_price: "1280.50" })

    expect(response.parsed_body["supplier_item"])
      .to include("unit_price" => "1280.5", "price_updated_by_staff_id" => manager.id, "price_updated_at" => be_present)
  end

  it "商品と仕入先の組は変えられず、無効にすると通常の仕入先から外れる" do
    supplier_id = record.supplier_id
    change(record, { active: false, supplier_id: create(:supplier, store:).id })

    expect(record.reload).to have_attributes(active: false, is_primary: false, supplier_id:)
  end

  it "通常の仕入先を切り替える。版が古ければ 409" do
    second = create(:supplier_item, store:, item: record.item)
    change(second, { lock_version: 9 }, :make_primary)
    expect(response.status).to eq 409

    change(second, {}, :make_primary)
    expect(response.parsed_body["supplier_item"]).to include("is_primary" => true)
    expect(record.reload).not_to be_is_primary
  end
end
