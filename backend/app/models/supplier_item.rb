# 商品仕入時設定（FR-04）。どの仕入先から、どの仕入単位で、いくらで買うか。
# 入数は「1仕入単位 ＝ 在庫単位いくつ」（例: 1ケース ＝ 12本）。単価 0 は未設定の意味。
class SupplierItem < ApplicationRecord
  include Audited

  belongs_to :store
  belongs_to :supplier
  belongs_to :item
  belongs_to :purchase_unit, class_name: "CodeValue", foreign_key: :purchase_unit_code_id, inverse_of: false
  belongs_to :price_updated_by, class_name: "Staff", foreign_key: :price_updated_by_staff_id, optional: true,
                                inverse_of: false

  validates :purchase_unit, code_value_type: CodeType::UNIT
  validates :item_id, uniqueness: { scope: :supplier_id }
  validates :is_primary, uniqueness: { scope: :item_id }, if: :is_primary?
  validates :units_per_purchase, numericality: { greater_than: 0, less_than: 10**9 }
  validates :unit_price, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }
  validates :units_per_purchase, decimal_places: -> { it.item&.base_unit }
  validates :unit_price, decimal_places: 2
  validates :is_primary, :active, inclusion: { in: [ true, false ] }
  validate :primary_must_be_active
  validate :price_change_must_be_recorded, if: :unit_price_changed?

  # 単価は必ずここから変える。変えた人と日時を一緒に残す（保存は呼び出し側で行う）。
  def change_unit_price(price, staff:)
    self.unit_price = price
    assign_attributes(price_updated_by: staff, price_updated_at: Time.current) if unit_price_changed?
  end

  # 在庫単位あたりの単価（例: 1ケース 1280 円 ÷ 12 本 ＝ 106.6667 円）。小数第4位まで残す
  def cost_per_base_unit = (unit_price / units_per_purchase).round(4)

  private

  def price_change_must_be_recorded
    errors.add(:unit_price, :recorder_required) unless price_updated_by && price_updated_at_changed?
  end

  # 通常の仕入先は発注で最初に選ばれるので、無効の仕入先を通常にしない
  def primary_must_be_active
    errors.add(:is_primary, :inactive) if is_primary? && !active?
  end
end
