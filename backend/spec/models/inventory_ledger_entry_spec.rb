require "rails_helper"

RSpec.describe InventoryLedgerEntry, type: :model do
  let(:entry) { create(:inventory_ledger_entry) }

  it "別の店舗の商品を指すと、DB の複合外部キーで弾く" do
    other = build(:inventory_ledger_entry, item: entry.item)

    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
