# 仕入先（FR-03）。発注書の宛名と、FAX などの発注方法を持つ。
class Supplier < ApplicationRecord
  include Audited

  PHONE_FORMAT = /\A[0-9+\-() ]+\z/

  belongs_to :store
  has_many :supplier_items, dependent: :restrict_with_exception
  belongs_to :order_method, class_name: "CodeValue", foreign_key: :order_method_code_id, optional: true,
                            inverse_of: false

  validates :order_method, code_value_type: CodeType::ORDER_METHOD
  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :store_id }
  validates :name_kana, presence: true, length: { maximum: 200 }
  validates :addressee, presence: true, length: { maximum: 100 }
  validates :fax_number, :phone_number, length: { maximum: 20 }, format: { with: PHONE_FORMAT }, allow_blank: true
  validates :active, inclusion: { in: [ true, false ] }
end
