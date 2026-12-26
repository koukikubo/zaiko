# 受払台帳。在庫が増えた・減った記録を1行ずつ足していく。在庫数は、この表の数量の合計で求める。
# 追記のみ。まちがいは行を直さず、打ち消す行（reversal）と正しい行（adjust）を足して直す。DB のトリガーでも守る。
class InventoryLedgerEntry < ApplicationRecord
  TYPES = %w[receive return nightly_count loss transfer_out transfer_in adjust reversal].freeze
  # 理由が要る種類と、その理由を選ぶ基本コード
  REASONS = { "loss" => CodeType::LOSS_REASON, "return" => CodeType::RECEIPT_DIFF,
              "adjust" => CodeType::CORRECTION_REASON, "reversal" => CodeType::CORRECTION_REASON }.freeze

  # 人が1行ずつ登録するもの。仕分完了・在庫チェックの行は、伝票の方の記録（AuditedSlip）で足りる
  AUDITED_TYPES = %w[loss adjust reversal].freeze

  belongs_to :store
  belongs_to :item
  belongs_to :stock_location
  belongs_to :receipt_line, optional: true
  belongs_to :inventory_count_line, optional: true
  belongs_to :reason_code, class_name: "CodeValue", optional: true, inverse_of: false
  belongs_to :reverses_entry, class_name: "InventoryLedgerEntry", optional: true, inverse_of: false
  belongs_to :recorded_by, class_name: "Staff", foreign_key: :recorded_by_staff_id, inverse_of: false

  validates :business_date, :operation_id, presence: true
  validates :unit_cost, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }
  validates :entry_type, inclusion: { in: TYPES }
  validates :quantity, numericality: { other_than: 0, greater_than: -10**9, less_than: 10**9 }
  validates :quantity, numericality: { greater_than: 0 }, if: -> { entry_type.in?(%w[receive transfer_in]) }
  validates :quantity, numericality: { less_than: 0 }, if: -> { entry_type.in?(%w[loss return transfer_out]) }
  validates :quantity, decimal_places: -> { it.item&.base_unit }, if: -> { entry_type.in?(%w[adjust loss]) }
  validates :receipt_line, presence: true, if: -> { entry_type == "receive" }
  validates :inventory_count_line, presence: true, if: -> { entry_type == "nightly_count" }
  validates :reverses_entry, presence: true, if: -> { entry_type == "reversal" }
  validates :reverses_entry, absence: true, unless: -> { entry_type == "reversal" }
  validates :reason_code, presence: true, if: -> { REASONS.key?(entry_type) }
  REASONS.each { |type, code| validates :reason_code, code_value_type: code, if: -> { entry_type == type } }

  after_create { AuditEvent.record(self, entry_type, business_date:) if entry_type.in?(AUDITED_TYPES) }

  def readonly? = persisted? || super
end
