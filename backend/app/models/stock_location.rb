# 保管場所（FR-05）。冷蔵庫・棚・生け簀など。本在庫は、足りないときに先に減らす場所。
class StockLocation < ApplicationRecord
  include Audited

  belongs_to :store
  belongs_to :location_type, class_name: "CodeValue", foreign_key: :location_type_code_id, inverse_of: false
  has_many :stock_location_items, dependent: :restrict_with_exception

  validates :location_type, code_value_type: CodeType::LOCATION_TYPE
  validates :name, presence: true, length: { maximum: 50 }, uniqueness: { scope: :store_id }
  validates :sort_order, numericality: { only_integer: true }
  validates :is_main_stock, :active, inclusion: { in: [ true, false ] }
end
