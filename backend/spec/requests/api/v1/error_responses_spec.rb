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

  stale = ActiveRecord::StaleObjectError.new(nil, "update")
  invalid = ActiveRecord::RecordInvalid.new(Store.new.tap(&:validate))
  {
    ServiceError::Forbidden.new("secret") => [ 403, "forbidden" ],
    ActiveRecord::RecordNotFound.new("secret") => [ 404, "not_found" ],
    ServiceError::Conflict.new("secret") => [ 409, "conflict" ],
    ActiveRecord::RecordNotUnique.new("secret") => [ 409, "conflict" ],
    stale => [ 409, "stale_object" ],
    invalid => [ 422, "validation_failed" ],
    ActiveRecord::CheckViolation.new("secret") => [ 422, "validation_failed" ],
    ActiveRecord::QueryCanceled.new("secret") => [ 503, "timeout" ],
    ActionController::ParameterMissing.new(:secret) => [ 400, "bad_request" ]
  }.each do |exception, (status, code)|
    it "#{exception.class} を #{status} #{code} にし、例外の中身を返さない" do
      allow_any_instance_of(Api::V1::HealthController).to receive(:show).and_raise(exception)
      get "/api/v1/health"

      expect([ response.status, response.parsed_body.dig("error", "code") ]).to eq [ status, code ]
      expect(response.body).not_to include("secret")
    end
  end

  it "入力の誤りは、項目とエラーの種類を details で返す" do
    allow_any_instance_of(Api::V1::HealthController).to receive(:show).and_raise(invalid)
    get "/api/v1/health"

    expect(response.parsed_body.dig("error", "details")).to include("field" => "name", "code" => "blank")
  end

  it "壊れた JSON は 400 にする" do
    allow_any_instance_of(Api::V1::HealthController).to receive(:show) { |controller| controller.params }
    get "/api/v1/health", env: { "rack.input" => StringIO.new("{"), "CONTENT_LENGTH" => "1",
                                 "CONTENT_TYPE" => "application/json" }

    expect(response.status).to eq 400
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
        "code" => "internal_error",
        "message" => "予期しないエラーが発生しました。"
      }
    )
    expect(response.body).not_to include("sensitive internal detail")
  end
end
