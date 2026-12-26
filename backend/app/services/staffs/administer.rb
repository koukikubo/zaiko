# 管理者が、ほかのスタッフの役割・有効・パスワードを変えるときの共通の流れ（FR-01、脅威モデル E2・E3）。
#
# 自分自身は変えられない。実行する人は必ず有効な管理者なので、
# これだけで「有効な管理者が1人もいなくなる」ことを防げる。
module Staffs
  class Administer
    # 鍵をかけて読み直したスタッフをブロックに渡し、そのスタッフを返す
    def self.call(staff:, by:)
      Staff.transaction do
        # 管理者2人が同時に互いを外すと0人になるので、店舗の行で順番に通し、読み直してから確かめる
        Store.lock.find(by.store_id)
        by.reload
        raise ServiceError::Forbidden, "管理者だけができる" unless by.active? && by.manager?

        target = Staff.lock.find_by!(store_id: by.store_id, id: staff.id)
        raise ServiceError::Conflict, "自分自身は変えられない" if target == by
        raise ActiveRecord::StaleObjectError.new(staff, "update") if target.lock_version != staff.lock_version

        yield target
        target
      end
    end
  end
end
