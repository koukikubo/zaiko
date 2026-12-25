# 発注書（FR-17）。仕入先ごとに作る。下書き → 発行済み → 受け取り済み。取り消しもある。
class PurchaseOrder < ApplicationRecord
  belongs_to :store
  belongs_to :supplier
  belongs_to :issued_by, class_name: "Staff", foreign_key: :issued_by_staff_id, optional: true, inverse_of: false
  has_many :lines, class_name: "PurchaseOrderLine", dependent: :restrict_with_exception, inverse_of: :purchase_order
  has_many :allocations, through: :lines

  enum :status, { draft: "draft", issued: "issued", received: "received", cancelled: "cancelled" }, validate: true

  validates :business_date, :delivery_date, presence: true
  # 二重保存を防ぐため、1つの仕入先へは1業務日付に1枚まで（取り消したものは数えない）
  validates :business_date, uniqueness: { scope: :supplier_id, conditions: -> { where.not(status: "cancelled") } },
                            unless: :cancelled?
  validates :delivery_date, comparison: { greater_than: :business_date }, if: -> { business_date && delivery_date }
  validates :issued_by, :issued_at, presence: true, if: -> { issued? || received? }
end
