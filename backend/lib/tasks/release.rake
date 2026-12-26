namespace :db do
  desc "本番の DB を新しい版に合わせる。表の持ち主のユーザーで流す（DB_APP_USERNAME: アプリ用のユーザー）"
  task release: "db:migrate" do
    DatabaseGrants.apply(ENV.fetch("DB_APP_USERNAME"))
  end
end
