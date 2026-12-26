module Api
  module V1
    # ログインの要る API の親。操作ごとに access を宣言する
    class BaseController < ApplicationController
      include Authentication
    end
  end
end
