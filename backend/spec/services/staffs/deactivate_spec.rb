require "rails_helper"

RSpec.describe Staffs::Deactivate do
  let(:store) { create(:store) }
  let(:manager) { create(:staff, store:, role: :manager) }
  let(:staff) { create(:staff, store:) }

  def deactivate(staff, by: manager) = described_class.call(staff:, by:)

  it "無効にし、その人のログインを消し、入力担当なら未選択に戻す" do
    device = create(:device, store:)
    Session.start!(device:, staff:, now: Time.current)
    other = Session.start!(device:, staff: manager, now: Time.current).tap { it.update!(operator: staff) }

    expect(deactivate(staff)).not_to be_active
    expect(Session.sole).to eq other
    expect(other.reload).to have_attributes(operator: nil, operator_active_at: nil)
  end

  it "自分自身は 409、管理者でない人は 403、別の店舗のスタッフは 404 にあたる例外" do
    expect { deactivate(manager) }.to raise_error(ServiceError::Conflict)
    expect { deactivate(manager, by: staff) }.to raise_error(ServiceError::Forbidden)
    expect { deactivate(create(:staff)) }.to raise_error(ActiveRecord::RecordNotFound)
    expect(Staff.where(active: false)).to be_empty
  end

  context "管理者2人が、同時に互いを無効にしたとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "後の人は失敗し、有効な管理者が1人残る" do
      second = create(:staff, store:, role: :manager)
      manager
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          Staff.transaction do
            deactivate(second)
            locked << true
            wait_until_another_connection_is_blocked
          end
        end
      end
      locked.pop

      expect { deactivate(Staff.find(manager.id), by: Staff.find(second.id)) }.to raise_error(ServiceError::Forbidden)
      first.join
      expect(Staff.where(role: :manager, active: true)).to eq [ manager ]
    end
  end
end
