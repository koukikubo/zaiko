# 発注書（FR-17）。仕入先ごとに作る。下書き → 発行済み → 受け取り済み。取り消しもある。
class PurchaseOrder < ApplicationRecord
  include AuditedSlip
  AUDITED_STATUSES = %w[issued cancelled].freeze

  belongs_to :store
  belongs_to :supplier
  belongs_to :issued_by, class_name: "Staff", foreign_key: :issued_by_staff_id, optional: true, inverse_of: false
  belongs_to :cancelled_by, class_name: "Staff", foreign_key: :cancelled_by_staff_id, optional: true, inverse_of: false
  has_many :lines, class_name: "PurchaseOrderLine", dependent: :restrict_with_exception, inverse_of: :purchase_order
  has_many :allocations, through: :lines

  enum :status, { draft: "draft", issued: "issued", received: "received", cancelled: "cancelled" }, validate: true

  validates :business_date, :delivery_date, presence: true
  # sequence: その仕入先への、その業務日付の何枚目か（取り消したものも数える）
  validates :sequence, numericality: { only_integer: true, greater_than: 0 },
                       uniqueness: { scope: [ :supplier_id, :business_date ] }
  validates :delivery_date, comparison: { greater_than: :business_date }, if: -> { business_date && delivery_date }
  validates :issued_by, :issued_at, presence: true, if: -> { issued? || received? }
end
