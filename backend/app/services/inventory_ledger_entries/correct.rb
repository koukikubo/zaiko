# 確定した台帳の記録を訂正する（FR-11）。元の行は変えず、打ち消す行（reversal）と正しい行（adjust）を足す。
#
# 訂正の行は、訂正した日の業務日付で記録する。過去の日付で足すと、出し終えた月の帳票の数が変わってしまう。
module InventoryLedgerEntries
  class Correct
    # 打ち消しの行と、2行で1組の移動は、1行だけ直すと在庫の合計が狂うので受け付けない
    CORRECTABLE_TYPES = %w[receive return nightly_count loss adjust].freeze

    def self.call(...) = new(...).call

    # correct_quantity: 正しい数量（入はプラス、出はマイナス）。0 なら打ち消すだけ
    def initialize(entry:, correct_quantity:, reason_code:, staff:, now:)
      @entry = entry
      @correct_quantity = correct_quantity
      @staff = staff
      @now = now
      @reason_code = reason_code
    end

    # 足した行の一覧（打ち消す行、正しい行）を返す
    def call
      raise ServiceError::Forbidden unless @staff.manager? && @staff.works_at?(@entry.store_id)
      raise ServiceError::Conflict, "#{@entry.entry_type} の行は訂正できません" unless @entry.entry_type.in?(CORRECTABLE_TYPES)

      InventoryLedgerEntry.transaction do
        store = Store.lock.find(@entry.store_id)
        raise ServiceError::Conflict, "すでに訂正した行です" if InventoryLedgerEntry.exists?(reverses_entry: @entry)

        shared = shared_attributes(BusinessDate.at(@now, store:))
        reversal = InventoryLedgerEntry.create!(**shared, entry_type: "reversal", quantity: -@entry.quantity,
                                                          reverses_entry: @entry)
        next [ reversal ] if @correct_quantity.zero?

        [ reversal, create_adjust(shared) ]
      end
    end

    private

    # 商品・場所・単価・元の記録は、元の行と同じにする
    def shared_attributes(business_date)
      @entry.slice(:store_id, :item_id, :stock_location_id, :unit_cost, :receipt_line_id, :inventory_count_line_id)
            .symbolize_keys.merge(business_date:, operation_id: SecureRandom.uuid, reason_code: @reason_code,
                                  recorded_by: @staff)
    end

    def create_adjust(shared)
      adjust = InventoryLedgerEntry.new(**shared, entry_type: "adjust", quantity: @correct_quantity)
      # 仕入がマイナス、ロスがプラスになる訂正は、符号の入れまちがい
      if @entry.entry_type.in?(%w[receive return loss]) && @correct_quantity.positive? != @entry.quantity.positive?
        adjust.errors.add(:quantity, :wrong_sign)
        raise ActiveRecord::RecordInvalid, adjust
      end
      adjust.tap(&:save!)
    end
  end
end
