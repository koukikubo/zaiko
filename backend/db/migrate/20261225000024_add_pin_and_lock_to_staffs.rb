class AddPinAndLockToStaffs < ActiveRecord::Migration[8.1]
  def change
    add_column :staffs, :pin_digest, :string # 未設定なら NULL
    add_column :staffs, :failed_attempts, :integer, null: false, default: 0
    add_column :staffs, :locked_until, :datetime
    add_check_constraint :staffs, "failed_attempts >= 0", name: "staffs_failed_attempts_non_negative"
  end
end
