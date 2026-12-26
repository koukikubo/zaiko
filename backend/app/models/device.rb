# 登録した端末（FR-01）。スタッフの一覧とログインは、登録した端末にだけ見せる。
class Device < ApplicationRecord
  include HasToken

  belongs_to :store
  belongs_to :registered_by, class_name: "Staff", foreign_key: :registered_by_staff_id, inverse_of: false

  validates :name, presence: true, length: { maximum: 50 }

  scope :usable, -> { where(revoked_at: nil) }
end
