# すべての API の入口で、端末・ログイン・権限を確かめる（FR-01、security-threat-model.md）。
# 操作ごとに access で「誰ができるか」を宣言する。宣言のない操作は 403（初期値は拒否）。
#   :public だれでも / :device 登録した端末 / :session ログイン中 / :operator 入力担当 / :manager 入力担当が管理者
module Authentication
  extend ActiveSupport::Concern

  DEVICE_COOKIE = "__Host-zaiko_device"
  SESSION_COOKIE = "__Host-zaiko_session"
  COOKIE_OPTIONS = { path: "/", httponly: true, secure: true, same_site: :lax }.freeze

  class Required < StandardError; end
  class OperatorRequired < StandardError; end

  included do
    include ActionController::Cookies
    class_attribute :access_levels, default: {}
    before_action :verify_origin, :authorize
    rescue_from(Required) { render_error(401, :unauthenticated) }
    rescue_from(OperatorRequired) { render_error(403, :operator_required) }
  end

  class_methods do
    def access(level, *actions) = self.access_levels = access_levels.merge(actions.index_with(level))
  end

  private

  attr_reader :current_session, :current_operator

  def now = @now ||= Time.current
  def current_store = current_device.store
  def current_device = @current_device ||= Device.usable.find_by_token(cookies[DEVICE_COOKIE])

  # Cookie は他のサイトからの要求にも付くので、書き込みは画面のオリジンからだけ受け付ける（CSRF）
  def verify_origin
    return if request.get? || request.head?
    raise ServiceError::Forbidden unless Rails.configuration.x.allowed_origins.include?(request.origin)
  end

  def authorize
    level = access_levels[action_name.to_sym] or raise ServiceError::Forbidden
    return if level == :public
    raise Required unless current_device&.store&.active?
    return if level == :device

    resume_session
    return if level == :session
    raise OperatorRequired if current_operator.nil?
    raise ServiceError::Forbidden if level == :manager && !current_operator.manager?
  end

  def resume_session
    session = Session.find_by_token(cookies[SESSION_COOKIE])
    raise Required unless session&.usable?(now) && session.device_id == current_device.id
    verify_csrf_token(session)

    session.record_use!(now)
    @current_session = session
    @current_operator = session.current_operator(now)
    Current.device, Current.login_staff, Current.staff = current_device, session.staff, current_operator
  rescue ActiveRecord::RecordNotFound # 確かめている間にログアウトされた
    raise Required
  end

  def verify_csrf_token(session)
    return if request.get? || request.head?
    sent = request.headers["X-CSRF-Token"].to_s
    raise ServiceError::Forbidden unless ActiveSupport::SecurityUtils.secure_compare(sent, session.csrf_token)
  end
end
