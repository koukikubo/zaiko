# 登録と変更を、保存と同じトランザクションで操作の記録（AuditEvent）に残す。
# モデルに置くのは、どの画面・サービスから変えても記録がもれないようにするため。
# update_all・update_columns では残らないので、残すべき変更には使わない。
module Audited
  extend ActiveSupport::Concern

  included do
    # 記録を足すと店舗の行にも触れる。発注などと同じ「店舗 → ほかの行」の順にして、互いに待ち合うのを防ぐ
    before_save { Store.lock("FOR KEY SHARE").find(AuditEvent.store_id_of(self)) if AuditEvent.store_id_of(self) }
    after_create { AuditEvent.record(self, "created") }
    after_update { AuditEvent.record(self, "updated") }
  end
end
