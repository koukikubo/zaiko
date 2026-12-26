require "json"

class ApiErrorMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    return @app.call(env) unless api_request?(env)

    status, headers, body = @app.call(env)

    if status == 404 || headers["X-Cascade"] == "pass"
      body.close if body.respond_to?(:close)

      return error_response(
        status: 404,
        code: "not_found",
        message: "指定されたリソースが見つかりません。"
      )
    end

    [ status, headers, body ]
  rescue ActionDispatch::Http::Parameters::ParseError
    raise unless api_request?(env)

    # 壊れた JSON は、コントローラーに届く前に例外になる
    error_response(status: 400, code: "bad_request", message: "リクエストの形が正しくありません。")
  rescue StandardError => exception
    raise unless api_request?(env)

    Rails.error.report(
      exception,
      handled: true,
      severity: :error,
      context: { request_id: env["action_dispatch.request_id"] }
    )

    error_response(
      status: 500,
      code: "internal_error",
      message: "予期しないエラーが発生しました。"
    )
  end

  private

  def api_request?(env)
    env["PATH_INFO"].to_s.start_with?("/api/")
  end

  def error_response(status:, code:, message:)
    body = JSON.generate(
      error: {
        code: code,
        message: message
      }
    )

    [
      status,
      {
        "Content-Type" => "application/json; charset=utf-8",
        "Content-Length" => body.bytesize.to_s,
        "Cache-Control" => "no-store"
      },
      [ body ]
    ]
  end
end
