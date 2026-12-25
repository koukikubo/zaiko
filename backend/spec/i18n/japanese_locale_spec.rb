require "rails_helper"

RSpec.describe "日本語の文言" do
  it "検証に失敗した save! は、日本語の文言で RecordInvalid を投げる" do
    expect { Store.new(code: "A01").save! }.to raise_error(ActiveRecord::RecordInvalid, /を入力してください/)
  end
end
