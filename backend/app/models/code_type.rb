# 基本コード（FR-19）。単位区分などの「選択肢の種類」を表す。
class CodeType < ApplicationRecord
  include Audited

  CODE_FORMAT = /\A[A-Z][A-Z0-9_]*\z/
  # プログラムが使う基本コード（システムで使用）。初期データで作る
  UNIT = "UNIT"
  LOCATION_TYPE = "LOCATION_TYPE"
  ORDER_METHOD = "ORDER_METHOD"
  RECEIPT_DIFF = "RECEIPT_DIFF"
  LOSS_REASON = "LOSS_REASON"
  CORRECTION_REASON = "CORRECTION_REASON"
  SYSTEM_NAMES = {
    UNIT => "単位区分", LOCATION_TYPE => "保管場所の種類", ORDER_METHOD => "発注方法",
    RECEIPT_DIFF => "検品の差異区分", LOSS_REASON => "ロス理由", CORRECTION_REASON => "訂正理由"
  }.freeze

  belongs_to :store
  has_many :code_values, dependent: :restrict_with_exception

  validates :code, presence: true, length: { maximum: 30 }, format: { with: CODE_FORMAT },
                   uniqueness: { scope: :store_id }
  validates :name, presence: true, length: { maximum: 50 }
  validates :description, length: { maximum: 200 }
  validates :system_reserved, :active, inclusion: { in: [ true, false ] }
  validate :reserved_code_must_not_change, on: :update
  before_destroy :reserved_must_not_be_destroyed

  private

  # プログラムがコードで見分けるので、システムで使う基本コードはコードの変更も削除もさせない
  def reserved_code_must_not_change
    errors.add(:code, :system_reserved) if system_reserved_was && code_changed?
  end

  def reserved_must_not_be_destroyed
    return unless system_reserved_was

    errors.add(:base, :system_reserved)
    throw :abort
  end
end
