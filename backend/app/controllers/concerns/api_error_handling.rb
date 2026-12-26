# 例外を、決めた形の JSON のエラーに直す（architecture-policies.md §7）。変換はここ1か所にまとめる。
# 例外のメッセージ・SQL・表の名前は返さない。ここにない例外は ApiErrorMiddleware が 500 にする。
module ApiErrorHandling
  extend ActiveSupport::Concern

  MESSAGES = {
    bad_request: "リクエストの形が正しくありません。",
    unauthenticated: "ログインしてください。",
    invalid_credentials: "名前またはパスワードが違います。続けて失敗すると、しばらくログインできません。",
    invalid_pin: "PIN が違います。続けて失敗すると、しばらく使えません。",
    invalid_password: "パスワードが違います。続けて失敗すると、しばらく使えません。",
    rate_limited: "回数が多すぎます。しばらく待ってからやり直してください。",
    operator_required: "入力担当を選んでください。",
    forbidden: "この操作をする権限がありません。",
    not_found: "指定されたリソースが見つかりません。",
    stale_object: "ほかの人が先に変更しました。読み込み直してください。",
    conflict: "今の状態ではこの操作はできません。読み込み直してください。",
    timeout: "時間がかかりすぎたため中止しました。範囲をせまくするか、しばらく待ってからやり直してください。",
    validation_failed: "入力内容を確認してください。",
    confirmation_required: "確かめることがあります。よければ、もう一度送ってください。",
    precondition_failed: "先に済ませる必要がある作業が残っています。"
  }.freeze

  included do
    rescue_from(ActionController::ParameterMissing, ActionController::BadRequest) { render_error(400, :bad_request) }
    rescue_from(ActionController::TooManyRequests) { render_error(429, :rate_limited) }
    rescue_from(ServiceError::Forbidden) { render_error(403, :forbidden) }
    rescue_from(ActiveRecord::RecordNotFound) { render_error(404, :not_found) }
    rescue_from(ActiveRecord::StaleObjectError) { render_error(409, :stale_object) }
    rescue_from(ServiceError::Conflict, ActiveRecord::RecordNotUnique, ActiveRecord::LockWaitTimeout,
                ActiveRecord::Deadlocked) { render_error(409, :conflict) }
    rescue_from(ActiveRecord::QueryCanceled) { render_error(503, :timeout) }
    rescue_from(ActiveRecord::RecordInvalid) { render_error(422, :validation_failed, details: error_details(it.record)) }
    rescue_from(ActiveRecord::InvalidForeignKey, ActiveRecord::CheckViolation, ActiveRecord::NotNullViolation,
                ActiveRecord::RangeError) { render_error(422, :validation_failed) }
    rescue_from(ServiceError::ConfirmationRequired) { render_error(422, :confirmation_required, details: it.details) }
    rescue_from(ServiceError::PreconditionFailed) { render_error(422, :precondition_failed, details: it.details.to_details) }
  end

  private

  def render_error(status, code, message: MESSAGES.fetch(code), details: [])
    render status:, json: { error: { code:, message:, details: }.compact_blank }
  end

  def error_details(record) = record.errors.map { { field: it.attribute, code: it.type } }
end
