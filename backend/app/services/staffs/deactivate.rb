# スタッフを無効にし、ログインをその場で切る（FR-01、脅威モデル E3・E5）。
#
# 自分自身は無効にできない。実行する人は必ず有効な管理者なので、
# これだけで「有効な管理者が1人もいなくなる」ことを防げる。
module Staffs
  class Deactivate
    def self.call(...) = new(...).call

    def initialize(staff:, by:)
      @staff = staff
      @by = by
    end

    def call
      Staff.transaction do
        # 管理者2人が同時に互いを無効にすると0人になるので、店舗の行で順番に通し、読み直してから確かめる
        Store.lock.find(@by.store_id)
        @by.reload
        raise ServiceError::Forbidden, "管理者だけが無効にできる" unless @by.active? && @by.manager?

        staff = Staff.lock.find_by!(store_id: @by.store_id, id: @staff.id)
        raise ServiceError::Conflict, "自分自身は無効にできない" if staff == @by

        staff.update!(active: false)
        end_sessions(staff)
        staff
      end
    end

    private

    def end_sessions(staff)
      sessions = Session.where(store_id: staff.store_id)
      sessions.where(staff:).delete_all
      sessions.where(operator: staff).update_all(operator_staff_id: nil, operator_active_at: nil)
    end
  end
end
