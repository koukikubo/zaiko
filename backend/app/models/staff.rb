# スタッフ。ログイン（Step 12）で使うパスワードは bcrypt でハッシュにして保存する。
class Staff < ApplicationRecord
  include Audited

  belongs_to :store

  PIN_FORMAT = /\A[0-9]{4,6}\z/

  has_secure_password
  # 入力担当の切り替えに使う短い暗証番号。未設定なら切り替えに使えない
  has_secure_password :pin, validations: false

  # 数字ではなく文字列で持つ（DB を直接見ても意味が分かり、並び替えで意味が変わらない）
  enum :role, { manager: "manager", staff: "staff" }, validate: true

  validates :name, presence: true, length: { maximum: 50 }, uniqueness: { scope: :store_id }
  validates :name_kana, presence: true, length: { maximum: 100 }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :pin, format: { with: PIN_FORMAT }, allow_nil: true
  validates :active, inclusion: { in: [ true, false ] }

  # 続けて失敗したため、ログインと切り替えを止めているか
  def locked?(now) = locked_until.present? && now < locked_until

  # その店舗で記録してよい、有効なスタッフか
  def works_at?(store_id) = active? && self.store_id == store_id
end
