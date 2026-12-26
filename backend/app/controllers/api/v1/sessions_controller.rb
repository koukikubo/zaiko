module Api
  module V1
    # 端末のログイン（FR-01）
    class SessionsController < BaseController
      access :session, :show, :destroy

      def show = render_session

      def destroy
        current_session.destroy!
        cookies.delete(SESSION_COOKIE, **COOKIE_OPTIONS)
        head :no_content
      end

      private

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
