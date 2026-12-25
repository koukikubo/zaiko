require "rails_helper"

RSpec.describe "db/seeds.rb" do
  def run_seeds(password:)
    stub_const("ENV", ENV.to_h.merge("SEED_MANAGER_PASSWORD" => password).compact)
    Rails.application.load_seed
  end

  it "店舗と最初の管理者を作る" do
    run_seeds(password: "first-manager-pass")

    manager = Staff.sole
    expect(manager).to have_attributes(role: "manager", store: Store.sole)
    expect(manager.authenticate("first-manager-pass")).to eq manager
  end

  it "プログラムが使う基本コードを、システムで使用（変更・削除できない）として作る" do
    run_seeds(password: "first-manager-pass")

    expect(CodeType.pluck(:code, :name, :system_reserved)).to match_array(
      [ [ "UNIT", "単位区分", true ], [ "LOCATION_TYPE", "保管場所の種類", true ], [ "ORDER_METHOD", "発注方法", true ],
        [ "RECEIPT_DIFF", "検品の差異区分", true ], [ "LOSS_REASON", "ロス理由", true ],
        [ "CORRECTION_REASON", "訂正理由", true ] ]
    )
  end

  it "何度実行しても増えず、パスワードも上書きしない" do
    run_seeds(password: "first-manager-pass")
    run_seeds(password: "another-pass")

    expect([ Store.count, Staff.count, CodeType.count ]).to eq [ 1, 1, 6 ]
    expect(Staff.sole.authenticate("first-manager-pass")).to be_truthy
  end

  it "パスワードの環境変数がなければ、管理者は作らない" do
    expect { run_seeds(password: nil) }.to output(/SEED_MANAGER_PASSWORD/).to_stderr

    expect([ Store.count, Staff.count, CodeType.count ]).to eq [ 1, 0, 6 ]
  end
end
