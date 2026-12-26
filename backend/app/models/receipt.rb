# 検品・仕分け（FR-18）。発注書1枚につき1件。発注外の納品（FR-07）は発注書を持たない。
class Receipt < ApplicationRecord
  include AuditedSlip
  AUDITED_STATUSES = %w[completed].freeze

  belongs_to :store
  belongs_to :purchase_order, optional: true
  belongs_to :supplier
  belongs_to :completed_by, class_name: "Staff", foreign_key: :completed_by_staff_id, optional: true, inverse_of: false
  has_many :lines, class_name: "ReceiptLine", dependent: :restrict_with_exception, inverse_of: :receipt

  enum :status, { sorting: "sorting", completed: "completed" }, validate: true

  validates :business_date, presence: true
  validates :idempotency_key, presence: true, uniqueness: true
  validates :purchase_order_id, uniqueness: true, allow_nil: true
  validates :completed_by, :completed_at, presence: true, if: :completed?
  validates :completed_at, absence: true, if: :sorting?
  validate :supplier_must_match_order

  private

  def supplier_must_match_order
    return if purchase_order.nil? || purchase_order.supplier_id == supplier_id

    errors.add(:supplier, :wrong_supplier)
  end
end
