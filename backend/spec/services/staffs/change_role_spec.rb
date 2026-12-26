require "rails_helper"

RSpec.describe Staffs::ChangeRole do
  let(:manager) { create(:staff, role: :manager) }
  let(:staff) { create(:staff, store: manager.store) }

  def change(staff, role, by: manager) = described_class.call(staff:, role:, by:)

  it "管理者が、ほかのスタッフの役割を変える" do
    expect(change(staff, "manager")).to be_manager
    expect(change(staff, "staff")).to be_staff
  end

  it "自分自身・管理者でない人・知らない役割は失敗し、変わらない" do
    expect { change(manager, "staff") }.to raise_error(ServiceError::Conflict)
    expect { change(staff, "manager", by: staff) }.to raise_error(ServiceError::Forbidden)
    expect { change(staff, "owner") }.to raise_error(ActiveRecord::RecordInvalid)
    expect([ manager, staff ].map { it.reload.role }).to eq %w[manager staff]
  end
end
