# 発注明細。発注数は仕入単位（ケースなど）。*_snapshot は発注した時点の控えで、集計には使わない。
class PurchaseOrderLine < ApplicationRecord
  belongs_to :store
  belongs_to :purchase_order
  belongs_to :supplier_item
  has_many :allocations, class_name: "PurchaseOrderAllocation", dependent: :restrict_with_exception,
                         inverse_of: :purchase_order_line

  validates :supplier_item_id, uniqueness: { scope: :purchase_order_id }
  validates :quantity, :units_per_purchase_snapshot, numericality: { greater_than: 0, less_than: 10**9 }
  validates :quantity, decimal_places: -> { it.supplier_item&.purchase_unit }
  validates :item_name_snapshot, presence: true, length: { maximum: 100 }
  validates :purchase_unit_name_snapshot, presence: true, length: { maximum: 50 }
  validates :unit_price_snapshot, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }
  validate :item_must_be_sold_by_supplier

  private

  def item_must_be_sold_by_supplier
    return if purchase_order.nil? || supplier_item.nil?

    errors.add(:supplier_item, :wrong_supplier) if purchase_order.supplier_id != supplier_item.supplier_id
  end
end
