# 端末のログイン（FR-01、決定記録 0004）。行を消せば、その場で使えなくなる。
# staff は端末にログインした人、operator は今入力している人（入力担当）。権限の判定は operator で行う。
class Session < ApplicationRecord
  include HasToken

  IDLE_LIMIT = 4.hours
  MAX_AGE = 16.hours
  OPERATOR_IDLE_LIMIT = 10.minutes

  belongs_to :store
  belongs_to :device
  belongs_to :staff
  belongs_to :operator, class_name: "Staff", foreign_key: :operator_staff_id, optional: true, inverse_of: false

  # ログインした人は、パスワードで本人と確かめたので、そのまま入力担当にする
  def self.start!(device:, staff:, now:)
    create!(store: device.store, device:, staff:, last_used_at: now, expires_at: now + MAX_AGE,
            operator: staff, operator_active_at: now)
  end

  # 期限だけでなく、店舗・端末・スタッフが今も有効かを毎回確かめる
  def usable?(now)
    now < expires_at && now < last_used_at + IDLE_LIMIT && store.active? && device.revoked_at.nil? && staff.active?
  end

  # 書き込みの要求に付けてもらう値。Cookie の値からしか作れない
  def csrf_token = OpenSSL::HMAC.hexdigest("SHA256", Rails.application.key_generator.generate_key("csrf"), token_digest)

  # 10分間操作がなければ、入力担当は未選択に戻る
  def current_operator(now)
    operator if operator&.active? && now < operator_active_at + OPERATOR_IDLE_LIMIT
  end

  # 操作があったことを記録し、期限を延ばす。切れた入力担当は未選択にする
  def record_use!(now)
    # 同時に入力担当を切り替えた要求と混ざらないよう、行に鍵をかけて読み直す
    with_lock do
      active = current_operator(now)
      update!(last_used_at: now, operator: active, operator_active_at: active && now)
    end
  end
end
