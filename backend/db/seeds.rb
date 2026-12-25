# 店舗と最初の管理者を作る（FR-23: 店舗の登録は画面ではなく初期データで行う）。
# 何度実行しても同じ結果になる。既にある行は変えない（パスワードも上書きしない）。
store = Store.find_or_create_by!(code: ENV.fetch("SEED_STORE_CODE", "asai")) do |new_store|
  new_store.name = ENV.fetch("SEED_STORE_NAME", "おおさか料理浅井")
end

# プログラムが使う基本コード。選択肢（kg・冷蔵庫など）は店ごとに違うので、管理者が画面で登録する
CodeType::SYSTEM_NAMES.each do |code, name|
  store.code_types.find_or_create_by!(code:) do |code_type|
    code_type.name = name
    code_type.system_reserved = true
  end
end

# パスワードはコードに書かず、環境変数で渡す
password = ENV["SEED_MANAGER_PASSWORD"]
if password.blank?
  warn "SEED_MANAGER_PASSWORD が未設定のため、最初の管理者は作りません"
  return
end

store.staffs.find_or_create_by!(name: ENV.fetch("SEED_MANAGER_NAME", "管理者")) do |manager|
  manager.name_kana = ENV.fetch("SEED_MANAGER_NAME_KANA", "かんりしゃ")
  manager.role = :manager
  manager.password = password
end
