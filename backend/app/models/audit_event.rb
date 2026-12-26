# 操作の記録（監査記録）。だれが・いつ・何を・どう変えたか。追記のみで、DB のトリガーでも守る。
# subject（対象）は種類ごとに表が違うので、DB の外部キーはない。
class AuditEvent < ApplicationRecord
  belongs_to :store
  belongs_to :subject, polymorphic: true, optional: true
  belongs_to :staff, optional: true
  belongs_to :login_staff, class_name: "Staff", optional: true, inverse_of: false
  belongs_to :device, optional: true

  validates :event, presence: true, length: { maximum: 50 }

  def readonly? = persisted? || super
end
