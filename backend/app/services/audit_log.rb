# ログインや端末の出来事を残す（FR-01、脅威モデル R2）。データの変更は伴わないので、呼ぶ側で書く。
# アプリのログと、操作の記録（AuditEvent）の両方に残す。パスワード・PIN・トークンは渡さない。
class AuditLog
  # store: わからなければ nil（ログだけに残す）/ staff_id: 本人。失敗のときは、試された人
  def self.write(event, store:, **ids)
    Rails.logger.info({ audit: event, at: Time.current.iso8601, store_id: store&.id, **ids }.to_json)
    AuditEvent.create!(store:, event:, **ids) if store
  end
end
