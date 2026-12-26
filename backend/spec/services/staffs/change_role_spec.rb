require "rails_helper"

RSpec.describe Staffs::ChangeRole do
  let(:manager) { create(:staff, role: :manager) }
  let(:staff) { create(:staff, store: manager.store) }

  def change(staff, role, by: manager) = described_class.call(staff:, role:, by:)

  it "管理者が、ほかのスタッフの役割を変える" do
    changed = change(staff, "manager")
    expect(changed).to be_manager
    expect(change(changed, "staff")).to be_staff
  end

  it "画面で開いた後に、ほかの管理者が変えていたら失敗する" do
    Staff.find(staff.id).update!(name: "改名")

    expect { change(staff, "manager") }.to raise_error(ActiveRecord::StaleObjectError)
  end

  it "自分自身・管理者でない人・知らない役割は失敗し、変わらない" do
    expect { change(manager, "staff") }.to raise_error(ServiceError::Conflict)
    expect { change(staff, "manager", by: staff) }.to raise_error(ServiceError::Forbidden)
    expect { change(staff, "owner") }.to raise_error(ActiveRecord::RecordInvalid)
    expect([ manager, staff ].map { it.reload.role }).to eq %w[manager staff]
  end
end
