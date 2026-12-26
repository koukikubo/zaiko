module Api
  module V1
    # マスタの一覧・1件・登録・変更に共通の動き。見るのはログイン中の全員、変えるのは管理者だけ。
    # 子クラスは次を書く。
    #   scope: 店舗で絞った検索の始まり / PERMITTED: 受け取る項目 / FIELDS: 返す項目
    #   REFERENCES: 受け取る ID の探し先（別の店舗の ID を 404 にする）
    # 削除はない。使わなくなったら active を false にする。
    class MastersController < BaseController
      REFERENCES = {}.freeze

      access :session, :index, :show
      access :manager, :create, :update

      def index
        records = params[:include_inactive] == "true" ? scope : scope.where(active: true)
        render_page(controller_name, records) { to_json_hash(it) }
      end

      def show = render_record(scope.find(params[:id]))
      def create = render_record(create_record(permitted), status: :created)

      def update
        record = scope.find(params[:id])
        verify_version(record)
        update_record(record, permitted)
        render_record(record)
      end

      private

      def create_record(attributes) = scope.create!(attributes)
      def update_record(record, attributes) = record.update!(attributes)
      def to_json_hash(record) = record.slice(:id, *self.class::FIELDS)
      def render_record(record, status: :ok) = render(status:, json: { controller_name.singularize => to_json_hash(record) })

      def permitted
        params.permit(*self.class::PERMITTED).tap do |attributes|
          self.class::REFERENCES.each do |key, association|
            current_store.public_send(association).find(attributes[key]) if attributes[key].present?
          end
        end
      end
    end
  end
end
