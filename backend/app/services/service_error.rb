# サービスが業務の決まりで断るときの例外。API の層で、決めた形のエラーに直す（architecture-policies.md §7）。
module ServiceError
  class Forbidden < StandardError; end # 403 forbidden
  class Conflict < StandardError; end  # 409 conflict（状態の競合）
end
