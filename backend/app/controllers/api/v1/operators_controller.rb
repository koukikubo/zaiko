module Api
  module V1
    # 入力担当の切り替えと、自分の PIN の設定（FR-01、決定記録 0004）
    class OperatorsController < BaseController
      access :session, :update, :destroy
      access :operator, :set_pin
      rate_limit to: 20, within: 5.minutes, by: -> { current_device.id }, only: %i[update set_pin]

      def update
        staff_id, pin = params.expect(:staff_id, :pin)
        staff = current_store.staffs.find_by(id: staff_id)
        return reject("operator_failed", staff, :invalid_pin) unless authenticated?(staff, pin, :pin)

        current_session.update!(operator: staff, operator_active_at: now)
        audit("operator_selected", staff)
        render json: { operator: staff.slice(:id, :name, :role) }
      end

      def destroy
        current_session.update!(operator: nil, operator_active_at: nil)
        head :no_content
      end

      # PIN は本人だけが決める。共用の PC なので、もう一度パスワードを確かめる
      def set_pin
        password, pin = params.expect(:password, :pin)
        return reject("pin_change_failed", current_operator, :invalid_password) unless
          authenticated?(current_operator, password, :password)

        current_operator.update!(pin:)
        audit("pin_changed", current_operator)
        head :no_content
      end

      private

      def authenticated?(staff, secret, kind) = Staffs::Authenticate.call(staff:, secret:, kind:, now:)

      # 401 にするとログインが切れたように見えるので、422 で返す
      def reject(event, staff, code)
        audit(event, staff)
        render_error(422, code)
      end

      def audit(event, staff) = AuditLog.write(event, store: current_store, device_id: current_device.id, staff_id: staff&.id,
                                                      login_staff_id: current_session.staff_id)
    end
  end
end
