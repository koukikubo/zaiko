# 認証まわりの出来事を、アプリのログに決まった形で残す（FR-01、脅威モデル R2）。
# 第2段で audit_events の表に移す。パスワード・PIN・トークンは渡さない。
class AuditLog
  def self.write(event, **ids) = Rails.logger.info({ audit: event, at: Time.current.iso8601, **ids }.to_json)
end
