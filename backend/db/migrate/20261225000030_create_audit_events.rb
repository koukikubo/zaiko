# 操作の記録（監査記録）。だれが・いつ・何を・どう変えたか。追記のみ
class CreateAuditEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_events do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.string :event, limit: 50, null: false
      t.string :subject_type, limit: 50 # 対象の種類（モデルの名前）
      t.bigint :subject_id
      t.date :business_date # 伝票日付。伝票の操作だけに入る
      t.bigint :staff_id # 操作した人（入力担当）。初期データなど、人の操作でなければ NULL
      t.bigint :login_staff_id
      t.bigint :device_id
      t.jsonb :changed_values, null: false, default: {} # { 項目 => [変更前, 変更後] }
      t.datetime :created_at, null: false # 入力した日時。追記のみなので updated_at は持たない

      t.index [ :store_id, :created_at ]
      t.index [ :store_id, :business_date ], where: "business_date IS NOT NULL"
      t.index [ :subject_type, :subject_id ]
      t.check_constraint "(subject_type IS NULL) = (subject_id IS NULL)", name: "audit_events_subject_complete"
    end

    { staffs: :staff_id, devices: :device_id }.each do |table, column|
      add_foreign_key :audit_events, table, column: [ :store_id, column ], primary_key: [ :store_id, :id ], on_delete: :restrict
    end
    add_foreign_key :audit_events, :staffs, column: [ :store_id, :login_staff_id ], primary_key: [ :store_id, :id ],
                                            on_delete: :restrict, name: "fk_audit_events_login_staff"

    reversible do |direction|
      direction.up { execute <<~SQL }
        CREATE FUNCTION forbid_audit_change() RETURNS trigger AS $$
        BEGIN
          RAISE EXCEPTION 'audit_events is append-only';
        END
        $$ LANGUAGE plpgsql;

        CREATE TRIGGER audit_events_append_only
        BEFORE UPDATE OR DELETE ON audit_events
        FOR EACH ROW EXECUTE FUNCTION forbid_audit_change();
      SQL
      direction.down { execute "DROP TRIGGER audit_events_append_only ON audit_events; DROP FUNCTION forbid_audit_change()" }
    end
  end
end
