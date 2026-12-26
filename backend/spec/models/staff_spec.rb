require "rails_helper"

RSpec.describe Staff, type: :model do
  it "店舗・名前・パスワードがあれば保存でき、役割の初期値は staff" do
    expect(create(:staff).reload).to have_attributes(role: "staff", active: true, lock_version: 0)
  end

  it "同じ店舗で同じ名前は、バリデーションと DB の一意制約の両方で弾く" do
    existing = create(:staff, name: "浅井")
    duplicate = build(:staff, store: existing.store, name: "浅井")

    expect(error_kinds(duplicate, :name)).to include(:taken)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "別の店舗なら同じ名前でもよい" do
    create(:staff, name: "浅井")

    expect(build(:staff, name: "浅井")).to be_valid
  end

  it "役割は manager・staff だけ。それ以外はバリデーションと DB の CHECK の両方で弾く" do
    staff = create(:staff, role: :manager)

    expect(error_kinds(staff.tap { it.role = "owner" }, :role)).to include(:inclusion)
    expect { staff.update_column(:role, "owner") }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "正しいパスワードで authenticate が通り、違えば false" do
    staff = create(:staff, password: "correct-horse-battery")

    expect(staff.authenticate("correct-horse-battery")).to eq staff
    expect(staff.authenticate("wrong")).to be false
  end

  it "スタッフのいる店舗は削除できない（DB の外部キー）" do
    staff = create(:staff)

    expect { staff.store.delete }.to raise_error(ActiveRecord::InvalidForeignKey)
  end

  it "PIN は数字 4〜6 桁だけ。bcrypt で保存し、未設定でもよい" do
    [ "123", "1234567", "12a4" ].each { expect(error_kinds(build(:staff, pin: it), :pin)).to include(:invalid) }
    staff = create(:staff, pin: "0123")

    expect(staff.pin_digest).not_to include("0123")
    expect(staff.authenticate_pin("0123")).to eq staff
    expect(create(:staff).pin_digest).to be_nil
  end

  it "PIN とパスワードをログに出さない" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)

    expect(filter.filter("pin" => "0123", "password" => "x", "pin_digest" => "y").values.uniq).to eq [ "[FILTERED]" ]
    expect(filter.filter("shipping" => "ok")).to eq("shipping" => "ok")
  end
end
