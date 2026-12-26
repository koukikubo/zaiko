# 伝票の状態が進んだこと（発行・取り消し・確定・完了）を、伝票日付つきで操作の記録（AuditEvent）に残す。
# 使うモデルは、残す状態を AUDITED_STATUSES に書く。途中保存は残さない。
module AuditedSlip
  extend ActiveSupport::Concern

  included do
    after_save do
      AuditEvent.record(self, status, business_date:) if saved_change_to_status? && status.in?(self.class::AUDITED_STATUSES)
    end
  end
end
