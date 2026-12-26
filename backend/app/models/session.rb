# 端末のログイン（FR-01、決定記録 0004）。行を消せば、その場で使えなくなる。
# staff は端末にログインした人、operator は今入力している人（入力担当）。権限の判定は operator で行う。
class Session < ApplicationRecord
  include HasToken

  MAX_AGE = 16.hours

  belongs_to :store
  belongs_to :device
  belongs_to :staff
  belongs_to :operator, class_name: "Staff", foreign_key: :operator_staff_id, optional: true, inverse_of: false

  # ログインした人は、パスワードで本人と確かめたので、そのまま入力担当にする
  def self.start!(device:, staff:, now:)
    create!(store: device.store, device:, staff:, last_used_at: now, expires_at: now + MAX_AGE,
            operator: staff, operator_active_at: now)
  end
end
