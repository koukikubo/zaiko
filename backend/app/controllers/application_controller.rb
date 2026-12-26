class ApplicationController < ActionController::API
  include ApiErrorHandling

  # 共用の端末のブラウザに、在庫やスタッフの情報を残さない
  before_action { response.headers["Cache-Control"] = "no-store" }
end
