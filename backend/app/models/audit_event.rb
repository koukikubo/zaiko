# 操作の記録（監査記録）。だれが・いつ・何を・どう変えたか。追記のみで、DB のトリガーでも守る。
# subject（対象）は種類ごとに表が違うので、DB の外部キーはない。
class AuditEvent < ApplicationRecord
  IGNORED = %w[id store_id created_at updated_at lock_version failed_attempts locked_until].freeze

  belongs_to :store
  belongs_to :subject, polymorphic: true, optional: true
  belongs_to :staff, optional: true
  belongs_to :login_staff, class_name: "Staff", optional: true, inverse_of: false
  belongs_to :device, optional: true

  validates :event, presence: true, length: { maximum: 50 }

  def self.store_id_of(subject) = subject.is_a?(Store) ? subject.id : subject.store_id

  # 保存した直後の subject について、変えた項目の前後と操作した人を残す。パスワードなどの値は残さない
  def self.record(subject, event, business_date: nil)
    changed_values = subject.saved_changes.except(*IGNORED)
                            .to_h { |name, values| [ name, name.end_with?("_digest") ? %w[*** ***] : values ] }
    return if changed_values.empty?

    create!(store_id: store_id_of(subject), event:, subject_type: subject.class.name, subject_id: subject.id, business_date:,
            changed_values:, staff: Current.staff, login_staff: Current.login_staff, device: Current.device)
  end

  def readonly? = persisted? || super
end
