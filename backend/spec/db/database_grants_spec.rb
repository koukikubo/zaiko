require "rails_helper"

RSpec.describe DatabaseGrants do
  let(:connection) { ActiveRecord::Base.connection }

  before do
    connection.execute("CREATE ROLE zaiko_app_spec")
    described_class.apply("zaiko_app_spec")
  end

  # アプリ用のユーザーになって SQL を流す。断られたら false
  def allowed?(sql)
    connection.transaction(requires_new: true) do
      connection.execute("SET LOCAL ROLE zaiko_app_spec")
      connection.execute(sql)
      connection.execute("RESET ROLE")
    end
    true
  rescue ActiveRecord::StatementInvalid => error
    raise unless error.cause.is_a?(PG::InsufficientPrivilege)
    false
  end

  it "読み書きはできるが、表を作る・変える・消す・空にすることはできない" do
    expect([ "SELECT * FROM items", "UPDATE items SET name = name", "SELECT nextval('items_id_seq')", "DELETE FROM sessions" ]).to all(satisfy { allowed?(it) })
    expect([ "CREATE TABLE x (id int)", "ALTER TABLE items ADD x int", "DROP TABLE items", "TRUNCATE sessions", "DELETE FROM items",
             "ALTER TABLE audit_events DISABLE TRIGGER ALL", "DELETE FROM schema_migrations" ]).to all(satisfy { !allowed?(it) })
  end

  it "台帳と操作の記録は、足すことだけができる" do
    described_class::APPEND_ONLY.each do |table|
      privileges = %w[SELECT INSERT UPDATE DELETE TRUNCATE].select { connection.select_value("SELECT has_table_privilege('zaiko_app_spec', '#{table}', '#{it}')") }
      expect(privileges).to eq %w[SELECT INSERT]
    end
  end
end
