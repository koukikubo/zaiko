require "rails_helper"

RSpec.describe "API error responses", type: :request do
  it "returns a common JSON 404 response for an unknown API path" do
    get "/api/v1/unknown"

    expect(response).to have_http_status(:not_found)
    expect(response.media_type).to eq("application/json")
    expect(response.parsed_body).to eq(
      "error" => {
        "code" => "not_found",
        "message" => "指定されたリソースが見つかりません。"
      }
    )
  end

  it "returns a generic JSON 500 response without exposing exception details" do
    allow_any_instance_of(Api::V1::HealthController)
      .to receive(:show)
      .and_raise(StandardError, "sensitive internal detail")

    get "/api/v1/health"

    expect(response).to have_http_status(:internal_server_error)
    expect(response.media_type).to eq("application/json")
    expect(response.parsed_body).to eq(
      "error" => {
        "code" => "internal_server_error",
        "message" => "予期しないエラーが発生しました。"
      }
    )
    expect(response.body).not_to include("sensitive internal detail")
  end
end
