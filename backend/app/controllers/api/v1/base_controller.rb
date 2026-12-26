module Api
  module V1
    # ログインの要る API の親。操作ごとに access を宣言する
    class BaseController < ApplicationController
      include Authentication

      private

      # 画面で開いた後に、ほかの人が変えていないか。版が送られてこなければ 422 にする
      def verify_version(record)
        return unless record.has_attribute?(:lock_version)
        if params[:lock_version].blank?
          record.errors.add(:lock_version, :blank)
          raise ActiveRecord::RecordInvalid, record
        end
        raise ActiveRecord::StaleObjectError.new(record, "update") if params[:lock_version].to_s != record.lock_version.to_s
      end
    end
  end
end
