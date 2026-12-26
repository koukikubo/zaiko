module Api
  module V1
    # スタッフの管理（FR-01）。役割・有効・パスワードは、ふつうの変更では受け取らず、専用の操作で変える
    class StaffsController < MastersController
      PERMITTED = %i[name name_kana].freeze
      FIELDS = [ *PERMITTED, :role, :active, :lock_version ].freeze

      access :manager, :index, :show, :change_role, :reset_password, :deactivate, :reactivate

      def change_role
        administer("staff_role_changed") { Staffs::ChangeRole.call(staff: it, role: params.expect(:role), by: current_operator) }
      end

      # 忘れたときに、管理者が新しいパスワードを決める。ロックも外し、前のログインは切る
      def reset_password
        password = params.expect(:password)
        administer("staff_password_reset") do |staff|
          Staffs::Administer.call(staff:, by: current_operator) do |target|
            target.update!(password:, failed_attempts: 0, locked_until: nil)
            Session.where(store_id: target.store_id, staff: target).delete_all
          end
        end
      end

      def deactivate = administer("staff_deactivated") { Staffs::Deactivate.call(staff: it, by: current_operator) }

      def reactivate
        administer("staff_reactivated") do |staff|
          Staffs::Administer.call(staff:, by: current_operator) { it.update!(active: true) }
        end
      end

      private

      def scope = current_store.staffs.order(:name_kana, :id)
      def create_record(attributes) = scope.create!(**attributes, **params.permit(:password))

      def administer(event)
        staff = yield scope.find(params[:id]).tap { verify_version(it) }
        AuditLog.write(event, device_id: current_device.id, login_staff_id: current_session.staff_id,
                              staff_id: current_operator.id, target_id: staff.id)
        render_record(staff)
      end
    end
  end
end
