# 商品（FR-02）。在庫は在庫単位（単位区分の選択肢）で数える。商品コードは自動で振る。
class Item < ApplicationRecord
  CODE_FORMAT = /\A(?!00000)[0-9]{5}\z/

  belongs_to :store
  belongs_to :item_category
  belongs_to :base_unit, class_name: "CodeValue", foreign_key: :base_unit_code_id, inverse_of: false
  has_many :stock_location_items, dependent: :restrict_with_exception
  has_many :supplier_items, dependent: :restrict_with_exception

  validates :base_unit, code_value_type: CodeType::UNIT
  validates :code, presence: true, format: { with: CODE_FORMAT }, uniqueness: { scope: :store_id }
  validates :name, presence: true, length: { maximum: 100 }
  validates :name_kana, presence: true, length: { maximum: 200 }
  validates :key_item, :active, inclusion: { in: [ true, false ] }

  # よみがなの先頭か、名前の一部で探す
  scope :search, lambda { |text|
    word = sanitize_sql_like(text)
    where("items.name_kana LIKE ? OR items.name LIKE ?", "#{word}%", "%#{word}%")
  }
end
