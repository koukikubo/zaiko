# 置き場所と定数（FR-05・FR-06）。「この商品を、この場所に、定数いくつで置く」という関係そのもの。
# 振り分けは入れる順（allocation_order）の小さい場所から入れ、足りないときは後ろの場所から減らす。
class StockLocationItem < ApplicationRecord
  include Audited

  belongs_to :store
  belongs_to :item
  belongs_to :stock_location

  validates :item_id, uniqueness: { scope: :stock_location_id }
  validates :par_quantity, numericality: { greater_than_or_equal_to: 0, less_than: 10**9 }
  validates :par_quantity, decimal_places: -> { it.item&.base_unit }
  validates :allocation_order, numericality: { only_integer: true }
  validates :active, inclusion: { in: [ true, false ] }
end
