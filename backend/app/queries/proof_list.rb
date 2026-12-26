# 伝票プルーフリスト（FR-24）。伝票の操作を、明細ごとに1行で並べる。操作の記録（AuditEvent）から作る。
# basis: 期間の見方。business_date（伝票日付）か entered_on（入力日付。実際に操作した日）
class ProofList
  # before・after: 発注は（なし → 発注数）、仕分けは（予定 → 入れた数）、在庫チェックは（帳簿 → 数えた残り）、訂正は（前 → 後）
  Row = Data.define(:business_date, :entered_at, :slip, :number, :operation, :staff, :item, :place, :before, :after, :unit, :reason)
  OPERATIONS = { "issued" => %w[発注書 発注], "cancelled" => %w[発注書 取り消し], "completed" => %w[仕分け 仕分完了],
                 "confirmed" => %w[在庫チェック 確定], "loss" => %w[ロス 登録], "reversal" => %w[訂正 訂正] }.freeze
  WITH_ITEM = { item: :base_unit }.freeze
  PRELOADS = { "PurchaseOrder" => :lines, "InventoryLedgerEntry" => [ :stock_location, :reason_code, :reverses_entry, WITH_ITEM ],
               "Receipt" => { lines: [ :stock_location, :diff_code, { supplier_item: WITH_ITEM } ] },
               "InventoryCount" => [ :stock_location, { lines: { stock_location_item: WITH_ITEM } } ] }.freeze

  def initialize(store:, basis:, from:, to:)
    @store = store
    zone = ActiveSupport::TimeZone[store.time_zone]
    period = { business_date: from..to }
    period = { created_at: from.in_time_zone(zone)...(to + 1).in_time_zone(zone) } if basis == "entered_on"
    @events = AuditEvent.where(store:, event: OPERATIONS.keys, **period).order(:created_at, :id).preload(:staff, :subject).to_a
    @events.group_by(&:subject_type).each do |type, events|
      ActiveRecord::Associations::Preloader.new(records: events.map(&:subject), associations: PRELOADS.fetch(type)).call
    end
  end

  def rows = @events.flat_map { |event| lines(event).map { row(event, it) } }

  private

  def row(event, line)
    slip, operation = OPERATIONS.fetch(event.event)
    Row.new(business_date: event.business_date, entered_at: event.created_at, slip:, operation:, number: event.subject_id,
            staff: event.staff&.name, **{ place: nil, before: nil, reason: nil }, **line)
  end

  def lines(event)
    case (subject = event.subject)
    when PurchaseOrder then subject.lines.map { order_line(it, cancelled: event.event == "cancelled") }
    when Receipt then subject.lines.map { receipt_line(it) }
    when InventoryCount then subject.lines.select(&:counted_quantity).map { count_line(it, subject.stock_location) }
    when InventoryLedgerEntry then [ ledger_line(subject) ]
    end
  end

  def order_line(line, cancelled:)
    before, after = cancelled ? [ line.quantity, 0 ] : [ nil, line.quantity ]
    { item: line.item_name_snapshot, unit: line.purchase_unit_name_snapshot, before:, after: }
  end

  def receipt_line(line)
    { **item(line.supplier_item.item), place: line.stock_location.name, before: line.planned_quantity,
      after: line.received_quantity, reason: line.diff_code&.name }
  end

  def count_line(line, stock_location)
    { **item(line.stock_location_item.item), place: stock_location.name, before: line.book_quantity, after: line.counted_quantity }
  end

  # 訂正は「打ち消す行」と「正しい行」で1組。打ち消す行に、前後の数をまとめて出す
  def ledger_line(entry)
    before, after = entry.reverses_entry ? [ entry.reverses_entry.quantity, adjusted[entry.operation_id] || 0 ] : [ nil, entry.quantity ]
    { **item(entry.item), place: entry.stock_location.name, before:, after:, reason: entry.reason_code&.name }
  end

  def item(item) = { item: item.name, unit: item.base_unit.name }

  def adjusted
    operation_ids = @events.filter_map { it.subject.try(:operation_id) }
    @adjusted ||= InventoryLedgerEntry.where(store: @store, entry_type: "adjust", operation_id: operation_ids)
                                      .pluck(:operation_id, :quantity).to_h
  end
end
