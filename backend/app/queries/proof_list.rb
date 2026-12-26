# 伝票プルーフリスト（FR-24）。伝票の操作を、明細ごとに1行で並べる。操作の記録（AuditEvent）から作る。
# basis: 期間の見方。business_date（伝票日付）か entered_on（入力日付。実際に操作した日）
# history: true なら操作をすべて出す。false なら、今も有効な伝票だけを、訂正した後の数で出す
class ProofList
  # before・after: 発注は（なし → 発注数）、仕分けは（予定 → 入れた数）、在庫チェックは（帳簿 → 数えた残り）、訂正は（前 → 後）
  Row = Data.define(:business_date, :entered_at, :slip, :number, :operation, :staff, :item, :place, :before, :after, :unit, :reason)
  OPERATIONS = { "issued" => %w[発注書 発注], "cancelled" => %w[発注書 取り消し], "completed" => %w[仕分け 仕分完了],
                 "confirmed" => %w[在庫チェック 確定], "loss" => %w[ロス 登録], "reversal" => %w[訂正 訂正],
                 "adjust" => %w[訂正 訂正後] }.freeze
  WITH_ITEM = { item: :base_unit }.freeze
  PRELOADS = { "PurchaseOrder" => :lines, "InventoryLedgerEntry" => [ :stock_location, :reason_code, :reverses_entry, WITH_ITEM ],
               "Receipt" => { lines: [ :stock_location, :diff_code, { supplier_item: WITH_ITEM } ] },
               "InventoryCount" => [ :stock_location, { lines: { stock_location_item: WITH_ITEM } } ] }.freeze

  def initialize(store:, basis:, from:, to:, history:)
    @store = store
    @history = history
    zone = ActiveSupport::TimeZone[store.time_zone]
    period = { business_date: from..to }
    period = { created_at: from.in_time_zone(zone)...(to + 1).in_time_zone(zone) } if basis == "entered_on"
    @events = AuditEvent.where(store:, event: OPERATIONS.keys, **period).order(:created_at, :id).preload(:staff, :subject).to_a
    @events.group_by(&:subject_type).each do |type, events|
      ActiveRecord::Associations::Preloader.new(records: events.map(&:subject), associations: PRELOADS.fetch(type)).call
    end
  end

  def rows = @events.select { shown?(it) }.flat_map { |event| lines(event).map { row(event, it) } }

  private

  def shown?(event)
    return event.event != "adjust" if @history # 前後の数は、打ち消す行（reversal）にまとめて出す

    entry = event.subject
    case event.event
    when "cancelled", "reversal" then false
    when "issued" then !entry.cancelled?
    # 仕分けと在庫チェックの訂正は、元の伝票の行に、訂正後の数で出る
    when "loss", "adjust" then reversed_ids.exclude?(entry.id) && !entry.receipt_line_id && !entry.inventory_count_line_id
    else true
    end
  end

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
      after: @history ? line.received_quantity : current_sums(:receipt_line_id)[line.id] || 0, reason: line.diff_code&.name }
  end

  def count_line(line, stock_location)
    after = @history ? line.counted_quantity : line.book_quantity + (current_sums(:inventory_count_line_id)[line.id] || 0)
    { **item(line.stock_location_item.item), place: stock_location.name, before: line.book_quantity, after: }
  end

  # 訂正は「打ち消す行」と「正しい行」で1組。打ち消す行に、前後の数をまとめて出す
  def ledger_line(entry)
    before, after = entry.reverses_entry ? [ entry.reverses_entry.quantity, adjusted[entry.operation_id] || 0 ] : [ nil, entry.quantity ]
    { **item(entry.item), place: entry.stock_location.name, before:, after:, reason: entry.reason_code&.name }
  end

  def item(item) = { item: item.name, unit: item.base_unit.name }

  def entries = InventoryLedgerEntry.where(store: @store)
  def subjects(type) = @events.map(&:subject).grep(type)

  def adjusted
    @adjusted ||= entries.where(entry_type: "adjust", operation_id: subjects(InventoryLedgerEntry).map(&:operation_id))
                         .pluck(:operation_id, :quantity).to_h
  end

  def reversed_ids = @reversed_ids ||= entries.where(reverses_entry_id: subjects(InventoryLedgerEntry)).pluck(:reverses_entry_id).to_set

  # 訂正の行も元の明細を指すので、台帳の合計が今の数（在庫チェックでは今の差）になる
  def current_sums(column)
    slips = subjects(column == :receipt_line_id ? Receipt : InventoryCount)
    (@current_sums ||= {})[column] ||= entries.where(column => slips.flat_map(&:line_ids)).group(column).sum(:quantity)
  end
end
