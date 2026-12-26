# サービスが業務の決まりで断るときの例外。API の層で、決めた形のエラーに直す（architecture-policies.md §7）。
module ServiceError
  class Forbidden < StandardError; end # 403 forbidden
  class Conflict < StandardError; end  # 409 conflict（状態の競合）

  # 422 confirmation_required。まちがいかもしれないので、人に確かめてから、わかったうえで送り直してもらう
  class ConfirmationRequired < StandardError
    attr_reader :details # [ { code: 確かめること, … } ]

    def initialize(details)
      @details = details
      super("確かめることがあります")
    end
  end

  # 422 precondition_failed。残っているもの（PendingDeliveries::Result など）を details で返す
  class PreconditionFailed < StandardError
    attr_reader :details

    def initialize(details)
      @details = details
      super("前提が満たされていません")
    end
  end
end
