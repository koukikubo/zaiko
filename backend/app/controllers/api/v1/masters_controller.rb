module Api
  module V1
    # マスタの一覧・1件に共通の動き。見るのはログイン中の全員。
    # 子クラスは次を書く。
    #   scope: 店舗で絞った検索の始まり / FIELDS: 返す項目
    # 削除はない。使わなくなったら active を false にする。
    class MastersController < BaseController
      PAGE_SIZE = 100

      access :session, :index, :show

      def index
        records = params[:include_inactive] == "true" ? scope : scope.where(active: true)
        page = params[:page].to_i.clamp(1, 10_000)
        found = records.offset((page - 1) * PAGE_SIZE).limit(PAGE_SIZE + 1).to_a
        render json: { controller_name => found.first(PAGE_SIZE).map { to_json_hash(it) },
                       next_page: (page + 1 if found.size > PAGE_SIZE) }
      end

      def show = render_record(scope.find(params[:id]))

      private

      def to_json_hash(record) = record.slice(:id, *self.class::FIELDS)
      def render_record(record) = render(json: { controller_name.singularize => to_json_hash(record) })
    end
  end
end
