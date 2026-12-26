require "rails_helper"

RSpec.describe Staffs::Authenticate do
  let(:staff) { create(:staff, password: "correct-horse-battery", pin: "0123") }
  let(:now) { Time.zone.parse("2026-12-16 09:00") }

  def attempt(secret, staff: self.staff, kind: :password, now: self.now) = described_class.call(staff:, secret:, kind:, now:)

  it "正しいパスワード・PIN なら true。取り違えたら false" do
    expect([ attempt("correct-horse-battery"), attempt("0123", kind: :pin) ]).to eq [ true, true ]
    expect([ attempt("0123"), attempt("correct-horse-battery", kind: :pin), attempt(nil) ]).to eq [ false, false, false ]
  end

  it "5回続けて失敗すると15分ロックし、その間は正しい値でも通さない。過ぎれば通る" do
    3.times { attempt("wrong") }
    2.times { attempt("9999", kind: :pin) } # パスワードと PIN を合わせて数える
    expect(AuditEvent.where(event: "staff_locked").sole.staff).to eq staff

    expect(attempt("correct-horse-battery", now: now + 15.minutes - 1.second)).to be false
    expect(attempt("correct-horse-battery", now: now + 15.minutes)).to be true
  end

  it "4回失敗しても、1回成功すれば数え直す" do
    2.times do
      4.times { attempt("wrong") }
      expect(attempt("correct-horse-battery")).to be true
    end
    expect(staff.reload).to have_attributes(failed_attempts: 0, locked_until: nil, lock_version: 0)
  end

  it "いない・無効・PIN が未設定のスタッフは、同じように false" do
    staff.update!(active: false)

    expect(attempt("correct-horse-battery")).to be false
    expect(attempt("x", staff: nil)).to be false
    expect(attempt("", staff: create(:staff), kind: :pin)).to be false
  end
end
