# スタッフ。ログイン（Step 12）で使うパスワードは bcrypt でハッシュにして保存する。
class Staff < ApplicationRecord
  belongs_to :store

  has_secure_password

  # 数字ではなく文字列で持つ（DB を直接見ても意味が分かり、並び替えで意味が変わらない）
  enum :role, { manager: "manager", staff: "staff" }, validate: true

  validates :name, presence: true, length: { maximum: 50 }, uniqueness: { scope: :store_id }
  validates :name_kana, presence: true, length: { maximum: 100 }
  validates :active, inclusion: { in: [ true, false ] }

  # その店舗で記録してよい、有効なスタッフか
  def works_at?(store_id) = active? && self.store_id == store_id
end
