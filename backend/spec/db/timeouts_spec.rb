require "rails_helper"

RSpec.describe "DB の待ち時間の上限" do
  it "鍵待ち・1つの SQL・開いたままのトランザクションに上限がある" do
    values = %w[lock_timeout statement_timeout idle_in_transaction_session_timeout].map { ActiveRecord::Base.connection.select_value("SHOW #{it}") }
    expect(values).to eq %w[5s 15s 1min]
  end

  it "上限を超えた SQL は止まり、API が 503 に直せる例外になる" do
    ActiveRecord::Base.connection.execute("SET LOCAL statement_timeout = '10ms'")
    expect { ActiveRecord::Base.connection.execute("SELECT pg_sleep(1)") }.to raise_error(ActiveRecord::QueryCanceled)
  end
end
