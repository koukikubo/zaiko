require "rails_helper"

RSpec.describe "GET /api/v1/health", type: :request do
  it "returns HTTP 200 with JSON status" do
    get "/api/v1/health"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")
    expect(response.parsed_body).to eq("status" => "ok")
    expect(response.headers["Cache-Control"]).to eq "no-store"
  end
end
