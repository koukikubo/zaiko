require "rails_helper"

RSpec.describe "/api/v1/inventory_ledger_entries", type: :request do
  let(:manager) { create(:staff, role: :manager) }
  let(:store) { manager.store }
  let(:reason) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::CORRECTION_REASON)) }
  let(:loss) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::LOSS_REASON)) }
  let!(:entry) { create(:inventory_ledger_entry, store:, entry_type: "loss", quantity: -3, reason_code: loss) }

  def correct(quantity, entry: self.entry, reason_code: reason, by: manager)
    post "/api/v1/inventory_ledger_entries/#{entry.id}/correct",
         params: { correct_quantity: quantity, reason_code_id: reason_code.id }, headers: sign_in(by), as: :json
  end

  def entries = response.parsed_body["inventory_ledger_entries"]

  it "管理者が訂正すると、打ち消す行と正しい行が足される。元の行は訂正済みになる" do
    correct("-2.5")
    expect(response.status).to eq 201
    expect(entries.pluck("entry_type", "quantity")).to eq [ [ "reversal", "3.0" ], [ "adjust", "-2.5" ] ]

    get "/api/v1/inventory_ledger_entries"
    expect(entries.pluck("id", "corrected").last).to eq [ entry.id, true ]
    correct("-2")
    expect([ response.status, error_code ]).to eq [ 409, "conflict" ]
  end

  it "スタッフは 403、別の店舗の行・理由は 404、数でない値は 400 で、何も足されない" do
    correct("-2", by: create(:staff, store:))
    expect(response.status).to eq 403
    { "-2" => { entry: create(:inventory_ledger_entry) }, "-1" => { reason_code: create(:code_value) } }.each do |quantity, bad|
      correct(quantity, **bad)
      expect(response.status).to eq 404
    end
    %w[x NaN].each { correct(it) && expect(response.status).to(eq(400)) }
    expect(InventoryLedgerEntry.where(store:).count).to eq 1
  end

  it "新しい順に返し、商品で絞れる。別の店舗の記録は出ない" do
    newer = create(:inventory_ledger_entry, store:)
    create(:inventory_ledger_entry)
    sign_in(create(:staff, store:))

    { {} => [ newer.id, entry.id ], { item_id: entry.item_id } => [ entry.id ] }.each do |params, ids|
      get("/api/v1/inventory_ledger_entries", params:)
      expect(entries.pluck("id")).to eq ids
    end
  end
end
