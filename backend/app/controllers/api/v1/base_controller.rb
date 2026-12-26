module Api
  module V1
    # ログインの要る API の親。操作ごとに access を宣言する
    class BaseController < ApplicationController
      include Authentication

      MAX_LINES = 500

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

      # 明細の配列。多すぎる明細で処理を長引かせない（脅威モデル D4）
      def expect_lines(*keys)
        lines = params.expect(lines: [ keys ])
        raise ActionController::BadRequest if lines.size > MAX_LINES
        lines.map { it.to_h.deep_symbolize_keys }
      end
    end
  end
end
