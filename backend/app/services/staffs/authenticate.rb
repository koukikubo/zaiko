# スタッフのパスワード・PIN を確かめる（FR-01）。ログインと入力担当の切り替えで使う。
#
# 5回続けて失敗したら15分ロックし、その間は正しい値でも通さない（総当たりを防ぐ）。
# 失敗の理由（いない・無効・ロック中・値が違う）は区別せず、false だけを返す。
module Staffs
  class Authenticate
    MAX_FAILURES = 5
    LOCK_PERIOD = 15.minutes
    # いないスタッフでも同じだけ時間をかけ、応答の速さから有無を推測させない
    DUMMY_COST = ActiveModel::SecurePassword.min_cost ? BCrypt::Engine::MIN_COST : BCrypt::Engine.cost
    DUMMY_DIGEST = BCrypt::Password.create("dummy", cost: DUMMY_COST).freeze

    def self.call(...) = new(...).call

    # kind: :password か :pin
    def initialize(staff:, secret:, kind:, now:)
      @staff = staff
      @secret = secret.to_s
      @kind = kind
      @now = now
    end

    def call
      return waste_time if @staff.nil?

      # 同時に何度も試されても失敗を数え落とさないよう、行に鍵をかけてから確かめる
      ok = @staff.with_lock do
        digest = @staff.public_send(:"#{@kind}_digest")
        next waste_time if !@staff.active? || @staff.locked?(@now) || digest.nil?

        BCrypt::Password.new(digest).is_password?(@secret) ? succeed : fail_once
      end
      # 記録は店舗の行にも触れるので、スタッフの行の鍵を外してから書く
      AuditLog.write("staff_locked", store: @staff.store, staff_id: @staff.id) if @newly_locked
      ok
    end

    private

    def waste_time
      BCrypt::Password.new(DUMMY_DIGEST).is_password?(@secret)
      false
    end

    # 失敗の回数は、マスタの編集とは関係ないので、楽観ロックの版を上げない（update_columns）
    def succeed
      @staff.update_columns(failed_attempts: 0, locked_until: nil)
      true
    end

    def fail_once
      failures = @staff.failed_attempts + 1
      if failures >= MAX_FAILURES
        @staff.update_columns(failed_attempts: 0, locked_until: @now + LOCK_PERIOD)
        @newly_locked = true
      else
        @staff.update_columns(failed_attempts: failures)
      end
      false
    end
  end
end
