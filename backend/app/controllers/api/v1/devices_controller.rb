module Api
  module V1
    # 端末の登録と失効（FR-01、脅威モデル S3・S5）
    class DevicesController < BaseController
      access :public, :create
      access :manager, :index, :destroy
      rate_limit to: 10, within: 15.minutes, only: :create

      def index
        devices = current_store.devices.usable.order(:id)
        render json: { devices: devices.map { it.slice(:id, :name, :created_at) } }
      end

      # まだ登録していない端末から呼ぶ。スタッフの一覧は見せられないので、名前は打ち込んでもらう
      def create
        code, name, password, device_name = params.expect(:store_code, :staff_name, :password, :device_name)
        manager = Store.find_by(code:, active: true)&.staffs&.find_by(name:, role: :manager)
        ok = Staffs::Authenticate.call(staff: manager, secret: password, kind: :password, now:)
        AuditLog.write("device_registration_failed", store: manager&.store, staff_id: manager&.id) unless ok
        return render_error(401, :invalid_credentials) unless ok

        device = manager.store.devices.create!(name: device_name, registered_by: manager)
        AuditLog.write("device_registered", store: manager.store, device_id: device.id, staff_id: manager.id)
        cookies[DEVICE_COOKIE] = { value: device.token, expires: 1.year, **COOKIE_OPTIONS }
        render status: :created, json: { device: device.slice(:id, :name) }
      end

      # なくした端末を止める。その端末のログインも消す
      def destroy
        device = current_store.devices.usable.find(params[:id])
        Device.transaction do
          device.update!(revoked_at: now)
          Session.where(store: current_store, device:).delete_all
        end
        AuditLog.write("device_revoked", store: current_store, device_id: device.id, login_staff_id: current_session.staff_id,
                                         staff_id: current_operator.id)
        head :no_content
      end
    end
  end
end
