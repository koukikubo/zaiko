module Api
  module V1
    # ログイン画面のプルダウンに出すスタッフ（FR-01）。登録した端末にだけ答える
    class LoginStaffsController < BaseController
      access :device, :index

      def index
        staffs = current_store.staffs.where(active: true).order(:name_kana, :id)
        render json: { staffs: staffs.map { it.slice(:id, :name) } }
      end
    end
  end
end
