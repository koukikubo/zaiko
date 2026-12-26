module Api
  module V1
    # 端末のログイン（FR-01）
    class SessionsController < BaseController
      access :device, :create
      access :session, :show, :destroy
      # スタッフごとのロックとは別に、端末ごとの回数も止める
      rate_limit to: 20, within: 5.minutes, by: -> { current_device.id }, only: :create

      def create
        staff_id, password = params.expect(:staff_id, :password)
        staff = current_store.staffs.find_by(id: staff_id)
        ok = Staffs::Authenticate.call(staff:, secret: password, kind: :password, now:)
        AuditLog.write(ok ? "login" : "login_failed", store: current_store, device_id: current_device.id, staff_id: staff&.id)
        return render_error(401, :invalid_credentials) unless ok

        start_session(staff)
        render_session(status: :created)
      end

      def show = render_session

      def destroy
        current_session.destroy!
        AuditLog.write("logout", store: current_store, device_id: current_device.id, staff_id: current_session.staff_id)
        cookies.delete(SESSION_COOKIE, **COOKIE_OPTIONS)
        head :no_content
      end

      private

      # 前のセッションは捨て、必ず新しいトークンにする（セッション固定の対策）
      def start_session(staff)
        Session.find_by_token(cookies[SESSION_COOKIE])&.destroy!
        @current_session = Session.start!(device: current_device, staff:, now:)
        @current_operator = staff
        cookies[SESSION_COOKIE] = { value: current_session.token, **COOKIE_OPTIONS }
      end

      def render_session(status: :ok)
        render status:, json: {
          store: { name: current_store.name },
          staff: staff_json(current_session.staff),
          operator: current_operator && staff_json(current_operator),
          csrf_token: current_session.csrf_token
        }
      end

      def staff_json(staff) = staff.slice(:id, :name, :role)
    end
  end
end
