module Api
  module V1
    # 店舗の設定（FR-23、システム共通設定）。ログイン中の店舗だけを扱うので、ID は受け取らない
    class StoresController < BaseController
      access :session, :show
      access :manager, :update

      def show = render_store

      def update
        verify_version(current_store)
        current_store.update!(params.permit(:name, :business_day_start, :decimal_enabled, :decimal_places, closed_wdays: []))
        render_store
      end

      private

      def render_store
        settings = current_store.slice(:name, :time_zone, :closed_wdays, :decimal_enabled, :decimal_places, :lock_version)
        render json: { store: settings.merge(business_day_start: current_store.business_day_start.strftime("%H:%M")) }
      end
    end
  end
end
