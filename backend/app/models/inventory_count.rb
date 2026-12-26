# 夜の在庫チェック（FR-17）。保管場所ごと・業務日付ごとに1件。
class InventoryCount < ApplicationRecord
  include AuditedSlip
  AUDITED_STATUSES = %w[confirmed].freeze

  belongs_to :store
  belongs_to :stock_location
  belongs_to :recorded_by, class_name: "Staff", foreign_key: :recorded_by_staff_id, inverse_of: false
  has_many :lines, class_name: "InventoryCountLine", dependent: :restrict_with_exception, inverse_of: :inventory_count

  enum :status, { draft: "draft", confirmed: "confirmed" }, validate: true

  validates :business_date, presence: true, uniqueness: { scope: :stock_location_id }
  validates :confirmed_at, presence: true, if: :confirmed?
  validates :confirmed_at, absence: true, if: :draft?
end
