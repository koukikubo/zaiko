# 商品（FR-02）。在庫は在庫単位（単位区分の選択肢）で数える。商品コードは自動で振る。
class Item < ApplicationRecord
  include Audited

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
  validate :unit_must_not_change_after_use, on: :update

  # よみがなの先頭か、名前の一部で探す
  scope :search, lambda { |text|
    word = sanitize_sql_like(text)
    where("items.name_kana LIKE ? OR items.name LIKE ?", "#{word}%", "%#{word}%")
  }

  private

  # 台帳・発注・在庫チェックの数は在庫単位で書いてある。単位を変えると、10 本が 10 ケースに化けてしまう
  def unit_must_not_change_after_use
    return unless base_unit_code_id_changed?

    used = InventoryLedgerEntry.exists?(item_id: id) ||
           [ PurchaseOrderLine, ReceiptLine ].any? { it.exists?(supplier_item: supplier_items) } ||
           InventoryCountLine.exists?(stock_location_item: stock_location_items)
    errors.add(:base_unit, :in_use) if used
  end
end
