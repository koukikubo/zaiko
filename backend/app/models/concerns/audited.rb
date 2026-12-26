# 登録と変更を、保存と同じトランザクションで操作の記録（AuditEvent）に残す。
# モデルに置くのは、どの画面・サービスから変えても記録がもれないようにするため。
# update_all・update_columns では残らないので、残すべき変更には使わない。
module Audited
  extend ActiveSupport::Concern

  IGNORED = %w[id store_id created_at updated_at lock_version failed_attempts locked_until].freeze

  included do
    # 記録を足すと店舗の行にも触れる。発注などと同じ「店舗 → ほかの行」の順にして、互いに待ち合うのを防ぐ
    before_save { Store.lock("FOR KEY SHARE").find(audited_store_id) if audited_store_id }
    after_create { write_audit("created") }
    after_update { write_audit("updated") }
  end

  private

  def audited_store_id = is_a?(Store) ? id : store_id

  def write_audit(event, **attributes)
    changed_values = saved_changes.except(*IGNORED).to_h { |name, values| [ name, name.end_with?("_digest") ? %w[*** ***] : values ] }
    return if changed_values.empty?

    AuditEvent.create!(store_id: audited_store_id, event:, subject_type: self.class.name, subject_id: id, changed_values:,
                       staff: Current.staff, login_staff: Current.login_staff, device: Current.device, **attributes)
  end
end
