# 仕分けの途中保存（FR-18）。予定と違った行だけ、入れた数・差異の理由・手入力の単価を直す。
#
# 明細を直したときも検品の版（lock_version）を上げる。仕分完了の画面を開いていた人が、
# 自分の見ていない数をそのまま完了するのを防ぐため。
module Receipts
  class SaveDraft
    CHANGEABLE = %i[received_quantity diff_code_id unit_price].freeze

    def self.call(...) = new(...).call

    # lines: [ { id:, received_quantity:, diff_code_id:, unit_price: 手入力の単価（マスタが 0 のときだけ使う） } ]
    def initialize(receipt:, staff:, lines:)
      @given = receipt
      @staff = staff
      @lines = lines
    end

    def call
      raise ServiceError::Forbidden unless @staff.works_at?(@given.store_id)

      Receipt.transaction do
        receipt = Receipt.lock.find(@given.id)
        raise ServiceError::Conflict, "仕分完了した検品は直せません" if receipt.completed?
        raise ActiveRecord::StaleObjectError.new(@given, "update") if receipt.lock_version != @given.lock_version

        CodeValue.where(store_id: receipt.store_id).find(@lines.pluck(:diff_code_id).compact_blank.uniq)
        lines = receipt.lines.find(@lines.pluck(:id).uniq).index_by(&:id)
        @lines.each { lines.fetch(it[:id].to_i).update!(it.slice(*CHANGEABLE)) }
        receipt.touch # 版も上がる
        receipt
      end
    end
  end
end
