require "rails_helper"

RSpec.describe SupplierItems::ResolveUnitPrice do
  let(:staff) { create(:staff, store: supplier_item.store) }

  def resolve(entered_price)
    described_class.call(supplier_item:, entered_price:, staff:)
  end

  context "マスタに単価があるとき" do
    let(:supplier_item) { create(:supplier_item, unit_price: "1280.00") }

    it "マスタの単価を使い、手入力の単価では変えない" do
      expect(resolve("1500")).to eq BigDecimal("1280")
      expect(supplier_item.reload.unit_price).to eq BigDecimal("1280")
    end
  end

  context "マスタが 0 円（未設定）のとき" do
    let(:supplier_item) { create(:supplier_item, unit_price: 0) }

    it "手入力の単価を使い、その単価でマスタを最新にして、入力した人を残す" do
      expect(resolve("980.50")).to eq BigDecimal("980.5")
      expect(supplier_item.reload).to have_attributes(unit_price: BigDecimal("980.5"), price_updated_by: staff)
    end

    it "手入力がなければ 0 のまま、マスタも変えない" do
      expect([ resolve(nil), resolve("") ]).to eq [ 0, 0 ]
      expect(supplier_item.reload.lock_version).to eq 0
    end

    it "マイナスの単価は検証で弾き、マスタを変えない" do
      expect { resolve("-1") }.to raise_error(ActiveRecord::RecordInvalid)
      expect(supplier_item.reload.unit_price).to eq 0
    end
  end
end
