module Api
  module V1
    # スタッフの管理（FR-01）
    class StaffsController < BaseController
      access :manager, :deactivate

      def deactivate
        staff = current_store.staffs.find(params[:id])
        Staffs::Deactivate.call(staff:, by: current_operator)
        AuditLog.write("staff_deactivated", device_id: current_device.id, login_staff_id: current_session.staff_id,
                                            staff_id: current_operator.id, target_id: staff.id)
        head :no_content
      end
    end
  end
end
