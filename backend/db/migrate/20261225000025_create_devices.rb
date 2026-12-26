class CreateDevices < ActiveRecord::Migration[8.1]
  def change
    create_table :devices do |t|
      t.references :store, null: false, index: false, foreign_key: { on_delete: :restrict }
      t.string :name, limit: 50, null: false
      t.string :token_digest, limit: 64, null: false
      t.bigint :registered_by_staff_id, null: false
      t.datetime :revoked_at # 失効させたら入る
      t.timestamps

      t.index [ :store_id, :id ], unique: true
      t.index :token_digest, unique: true
    end

    add_foreign_key :devices, :staffs, column: [ :store_id, :registered_by_staff_id ],
                                       primary_key: [ :store_id, :id ], on_delete: :restrict
  end
end
