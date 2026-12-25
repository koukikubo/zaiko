# 商品仕入時設定（FR-04）。どの仕入先から、どの仕入単位で、いくらで買うか。
# 入数は「1仕入単位 ＝ 在庫単位いくつ」（例: 1ケース ＝ 12本）。単価 0 は未設定の意味。
class SupplierItem < ApplicationRecord
  belongs_to :store
  belongs_to :supplier
  belongs_to :item
  belongs_to :purchase_unit, class_name: "CodeValue", foreign_key: :purchase_unit_code_id, inverse_of: false

  validates :purchase_unit, code_value_type: CodeType::UNIT
  validates :item_id, uniqueness: { scope: :supplier_id }
  validates :is_primary, uniqueness: { scope: :item_id }, if: :is_primary?
  validates :units_per_purchase, numericality: { greater_than: 0, less_than: 10**9 }
  validates :unit_price, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }
  validates :is_primary, :active, inclusion: { in: [ true, false ] }
  validate :primary_must_be_active

  private

  # 通常の仕入先は発注で最初に選ばれるので、無効の仕入先を通常にしない
  def primary_must_be_active
    errors.add(:is_primary, :inactive) if is_primary? && !active?
  end
end
