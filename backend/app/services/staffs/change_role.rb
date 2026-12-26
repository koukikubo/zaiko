# スタッフの役割（管理者・スタッフ）を変える（FR-01、脅威モデル E2）。
module Staffs
  class ChangeRole
    def self.call(staff:, role:, by:) = Administer.call(staff:, by:) { it.update!(role:) }
  end
end
