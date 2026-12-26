require "rails_helper"

RSpec.describe "外に開いている入口" do
  it "自分で書いた API のほかは開いていない" do
    paths = Rails.application.routes.routes.map { it.path.spec.to_s }.reject { it.start_with?("/api/v1/") }
    expect(paths).to be_empty
  end
end
