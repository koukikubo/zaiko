require "rails_helper"

# 発注の保存の、境界値と、断るとき・競合したとき
RSpec.describe PurchaseOrders::Issue, "境界値・失敗・競合" do
  let(:supplier_item) { create(:supplier_item, units_per_purchase: 12) }
  let(:store) { supplier_item.store }
  let(:staff) { create(:staff, store:) }
  let(:now) { Time.zone.parse("2026-12-15 23:00") }

  def line(supplier_item, planned: 24, **attributes)
    placement = create(:stock_location_item, store: supplier_item.store, item: supplier_item.item)
    { supplier_item_id: supplier_item.id, quantity: 2, **attributes,
      allocations: [ { stock_location_item_id: placement.id, planned_quantity: planned } ] }
  end

  def issue(*lines, staff: self.staff, **options) = described_class.call(store:, staff:, lines:, now:, **options)

  it "数えた場所には「数えていない」の印を付けない（0 と数えた場所も）" do
    ordered = line(supplier_item)
    placement = StockLocationItem.last
    inventory_count = create(:inventory_count, store:, stock_location: placement.stock_location, status: "confirmed",
                                               confirmed_at: now, business_date: Date.new(2026, 12, 15))
    create(:inventory_count_line, store:, inventory_count:, stock_location_item: placement, counted_quantity: 0)

    expect(issue(ordered).sole.allocations.sole.from_unchecked).to be false
  end

  it "マスタの単価が 0 なら、手入力の単価を控えに使い、マスタを最新にする" do
    expect(issue(line(supplier_item, unit_price: "980")).sole.lines.sole.unit_price_snapshot).to eq 980
    expect(supplier_item.reload).to have_attributes(unit_price: 980, price_updated_by: staff)
  end

  it "1つの仕入先で予定の合計が届く数と違えば、ほかの仕入先の発注書も作らない" do
    other = create(:supplier_item, store:, units_per_purchase: 12)

    expect { issue(line(other), line(supplier_item, planned: 23)) }.to raise_error(ActiveRecord::RecordInvalid) do |error|
      expect(error.record.errors.of_kind?(:allocations, :total_mismatch)).to be true
    end
    expect(PurchaseOrder.count).to eq 0
  end

  it "同じ仕入先への2枚目は、1枚目を知っているときだけ保存できる。追加の二度押しも防ぐ" do
    lines = line(supplier_item)
    first = issue(lines).sole
    expect { issue(lines) }.to raise_error(ServiceError::Conflict)

    expect(issue(lines, known_order_ids: [ first.id ]).sole.sequence).to eq 2
    expect { issue(lines, known_order_ids: [ first.id ]) }.to raise_error(ServiceError::Conflict)
    expect(PurchaseOrder.pluck(:sequence)).to contain_exactly(1, 2)
  end

  it "別の店舗の商品・無効な仕入先の商品は、見つからない扱いにする" do
    supplier_item.supplier.update!(active: false)

    [ create(:supplier_item), supplier_item ].each do |unavailable|
      expect { issue(line(unavailable)) }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  it "案を出した後に無効になった保管場所へは振り分けられない" do
    ordered = line(supplier_item)
    StockLocation.last.update!(active: false)

    expect { issue(ordered) }.to raise_error(ActiveRecord::RecordNotFound)
  end

  it "別の店舗のスタッフは断る" do
    expect { issue(staff: create(:staff)) }.to raise_error(ServiceError::Forbidden)
  end

  context "2人が別々の画面から同時に保存したとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "後の人は先の人が終わるのを待ち、発注書は1枚のまま" do
      # 商品の行の鍵ではなく、店舗の行の鍵で待つことを見るため、別の商品にする
      first_line, second_line = [ supplier_item, create(:supplier_item, store:, supplier: supplier_item.supplier) ].map { line(it) }
      second_line[:allocations].first[:planned_quantity] = 2
      staff
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          PurchaseOrder.transaction do
            issue(first_line)
            locked << true
            wait_until_another_connection_is_blocked
          end
        end
      end
      locked.pop

      expect { issue(second_line) }.to raise_error(ServiceError::Conflict)
      first.join
      expect(PurchaseOrder.count).to eq 1
    end
  end
end
