class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.bigint :device_id, null: false
      t.bigint :staff_id, null: false
      t.bigint :operator_staff_id # 入力担当。未選択なら NULL
      t.datetime :operator_active_at
      t.string :token_digest, limit: 64, null: false
      t.datetime :last_used_at, null: false
      t.datetime :expires_at, null: false
      t.timestamps

      t.index :token_digest, unique: true
      t.index [ :store_id, :device_id ]
      t.index [ :store_id, :staff_id ]
      t.index [ :store_id, :operator_staff_id ]
      t.check_constraint "(operator_staff_id IS NULL) = (operator_active_at IS NULL)", name: "sessions_operator_complete"
    end

    { devices: :device_id, staffs: :staff_id }.each do |table, column|
      add_foreign_key :sessions, table, column: [ :store_id, column ], primary_key: [ :store_id, :id ], on_delete: :restrict
    end
    add_foreign_key :sessions, :staffs, column: [ :store_id, :operator_staff_id ], primary_key: [ :store_id, :id ],
                                        on_delete: :restrict, name: "fk_sessions_operator"
  end
end
