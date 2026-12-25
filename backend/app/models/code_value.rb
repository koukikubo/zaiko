# 選択肢（FR-19）。基本コードの下に子、子の下に孫まで持てる。番号は基本コードの中で一意。
class CodeValue < ApplicationRecord
  CODE_FORMAT = /\A(?!00000)[0-9]{5}\z/

  belongs_to :store
  belongs_to :code_type
  belongs_to :parent, class_name: "CodeValue", optional: true

  validates :code, presence: true, format: { with: CODE_FORMAT }, uniqueness: { scope: :code_type_id }
  validates :name, presence: true, length: { maximum: 50 }
  validates :note, length: { maximum: 100 }
  validates :decimal_places, numericality: { only_integer: true, in: 0..3 }, allow_nil: true
  validates :sort_order, numericality: { only_integer: true }
  validates :system_key, length: { maximum: 30 }, uniqueness: { scope: :code_type_id }, allow_nil: true
  validates :system_reserved, :active, inclusion: { in: [ true, false ] }
end
