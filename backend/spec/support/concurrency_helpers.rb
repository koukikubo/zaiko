# 競合のテストで、処理が本当に重なったことを確かめる。
module ConcurrencyHelpers
  # 今の接続が持つ鍵を、別の接続が待ち始めるまで待つ。期限までに待つ接続が現れなければ失敗にする。
  # 決まった時間の sleep だと、遅い環境で処理が重ならず、鍵を消しても気づけないことがある。
  def wait_until_another_connection_is_blocked(timeout: 5)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    sql = "SELECT EXISTS (SELECT 1 FROM pg_locks WHERE NOT granted AND pg_backend_pid() = ANY(pg_blocking_pids(pid)))"

    until ActiveRecord::Base.connection.select_value(sql)
      raise "鍵を待つ接続が現れなかった" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.01
    end
  end
end

RSpec.configure { |config| config.include ConcurrencyHelpers }
