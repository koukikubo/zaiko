# いまの要求で操作している人と端末。操作の記録（AuditEvent）に使う。要求が終わると Rails が空に戻す。
class Current < ActiveSupport::CurrentAttributes
  attribute :staff, :login_staff, :device
end
