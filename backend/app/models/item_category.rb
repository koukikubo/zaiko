# 商品カテゴリ（FR-02）。大分類 → 中分類 → 小分類の3段の木。
class ItemCategory < ApplicationRecord
  belongs_to :store
  belongs_to :parent, class_name: "ItemCategory", optional: true
  has_many :children, class_name: "ItemCategory", foreign_key: :parent_id, dependent: :restrict_with_exception,
                      inverse_of: :parent

  # 階層は入力させず、親から決める（大分類は 1、その下は親の階層 ＋ 1）
  before_validation { self.depth = parent ? parent.depth.to_i + 1 : 1 }

  validates :depth, numericality: { only_integer: true, in: 1..3 }
  validates :name, presence: true, length: { maximum: 50 }, uniqueness: { scope: [ :store_id, :parent_id ] }
  validates :sort_order, numericality: { only_integer: true }
  validates :active, inclusion: { in: [ true, false ] }
  validate :parent_must_keep_tree

  private

  # 階層が必ず1つずつ増えれば、循環は起きない。
  # そのため、自分を親にすることと、子を持つカテゴリを動かすこと（子の階層がずれる）を拒否する。
  def parent_must_keep_tree
    errors.add(:parent, :has_children) if persisted? && parent_id_changed? && children.exists?
    return if parent.nil?

    errors.add(:parent, :invalid) if parent.store_id != store_id || (persisted? && parent_id == id)
  end
end
