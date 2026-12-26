# アプリ用の DB ユーザーに、要る権限だけを渡す（脅威モデル E6・T5・R4）。
# アプリに不具合や侵入があっても、表を消す・作る・空にする（TRUNCATE）ことと、記録の書き換えはできない。
# 表を作るユーザー（持ち主）で、Migration のたびに流す。新しい表は、流すまでアプリから使えない。
class DatabaseGrants
  READ_ONLY = %w[schema_migrations ar_internal_metadata].freeze
  APPEND_ONLY = %w[inventory_ledger_entries audit_events].freeze
  # 行を消してよい表。ほかの表の行は、無効・取り消しにするだけで消さない
  DELETABLE = %w[sessions receipt_lines].freeze

  def self.apply(role, connection: ActiveRecord::Base.connection)
    user = connection.quote_column_name(role)
    list = ->(tables) { tables.map { connection.quote_table_name(it) }.join(", ") }
    writable = connection.tables - READ_ONLY - APPEND_ONLY

    connection.transaction do
      connection.execute(<<~SQL)
        REVOKE CREATE ON SCHEMA public FROM PUBLIC;
        REVOKE ALL ON ALL TABLES IN SCHEMA public FROM #{user};
        GRANT USAGE ON SCHEMA public TO #{user};
        GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO #{user};
        GRANT SELECT ON ALL TABLES IN SCHEMA public TO #{user};
        GRANT INSERT ON #{list.(APPEND_ONLY + writable)} TO #{user};
        GRANT UPDATE ON #{list.(writable)} TO #{user};
        GRANT DELETE ON #{list.(DELETABLE)} TO #{user};
      SQL
    end
  end
end
