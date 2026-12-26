# スタッフを無効にし、ログインをその場で切る（FR-01、脅威モデル E5）。
module Staffs
  class Deactivate
    def self.call(staff:, by:)
      Administer.call(staff:, by:) do |target|
        target.update!(active: false)
        sessions = Session.where(store_id: target.store_id)
        sessions.where(staff: target).delete_all
        sessions.where(operator: target).update_all(operator_staff_id: nil, operator_active_at: nil)
      end
    end
  end
end
