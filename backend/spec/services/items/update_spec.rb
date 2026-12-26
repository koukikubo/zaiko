require "rails_helper"

RSpec.describe Items::Update do
  let(:placement) { create(:stock_location_item) }
  let(:item) { placement.item }
  let(:unit) { create(:code_value, code_type: item.base_unit.code_type) }

  def change_unit = described_class.call(item:, attributes: { base_unit_code_id: unit.id })

  it "まだ使っていない商品は、在庫単位を変えられる" do
    expect(change_unit.reload.base_unit).to eq unit
  end

  it "発注した商品は、まだ届いていなくても変えられない" do
    supplier_item = create(:supplier_item, store: item.store, item:)
    order = create(:purchase_order, store: item.store, supplier: supplier_item.supplier)
    create(:purchase_order_line, store: item.store, purchase_order: order, supplier_item:)

    expect { change_unit }.to raise_error(ActiveRecord::RecordInvalid)
  end

  context "在庫チェックを始めるのと同時に変えたとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "先の人が終わるのを待ってから確かめ、変えられない" do
      [ unit, staff = create(:staff, store: item.store) ]
      started = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          InventoryCount.transaction do
            InventoryCounts::Start.call(stock_location: placement.stock_location, staff:, now: Time.current)
            started << true
            wait_until_another_connection_is_blocked
          end
        end
      end
      started.pop

      expect { change_unit }.to raise_error(ActiveRecord::RecordInvalid)
      first.join
    end
  end
end
