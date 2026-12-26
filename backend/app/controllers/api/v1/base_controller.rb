module Api
  module V1
    # ログインの要る API の親。操作ごとに access を宣言する
    class BaseController < ApplicationController
      include Authentication

      MAX_LINES = 500
      PAGE_SIZE = 100

      private

      # 画面で開いた後に、ほかの人が変えていないか。版が送られてこなければ 422 にする
      def verify_version(record)
        return unless record.has_attribute?(:lock_version)
        require_version(record)
        raise ActiveRecord::StaleObjectError.new(record, "update") if params[:lock_version].to_s != record.lock_version.to_s
      end

      def require_version(record)
        return if params[:lock_version].present?
        record.errors.add(:lock_version, :blank)
        raise ActiveRecord::RecordInvalid, record
      end

      # サービスに渡す行。版は画面が見ていたものにする（比べるのは、サービスが鍵をかけた後）
      def with_sent_version(scope)
        scope.find(params[:id]).tap { require_version(it) }.tap { it.lock_version = params[:lock_version].to_i }
      end

      # 数でない値（NaN・Infinity も）は nil
      def parse_decimal(text) = BigDecimal(text.to_s, exception: false)&.then { it if it.finite? }

      # 日付（2026-12-16 の形）。まちがっていれば 400
      def sent_date(key)
        Date.strptime(params.expect(key).to_s, "%Y-%m-%d")
      rescue Date::Error
        raise ActionController::BadRequest
      end

      # 一覧を PAGE_SIZE 件ずつ返す。1件多く読み、続きがあるかを見る
      def render_page(key, records, &to_json)
        page = params[:page].to_i.clamp(1, 10_000)
        found = records.offset((page - 1) * PAGE_SIZE).limit(PAGE_SIZE + 1).to_a
        render json: { key => found.first(PAGE_SIZE).map(&to_json), next_page: (page + 1 if found.size > PAGE_SIZE) }
      end

      # 明細の配列。多すぎる明細で処理を長引かせない（脅威モデル D4）
      def expect_lines(*keys)
        lines = params.expect(lines: [ keys ])
        raise ActionController::BadRequest if lines.size > MAX_LINES
        lines.map { it.to_h.deep_symbolize_keys }
      end
    end
  end
end
