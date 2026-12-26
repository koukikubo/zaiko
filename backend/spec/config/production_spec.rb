require "rails_helper"
require "open3"

# 本番の設定は、ほかのテストでは読み込まれない。別のプロセスで本番として起動して確かめる
RSpec.describe "本番の設定" do
  def boot(env)
    script = <<~RUBY
      get = ->(host, path) { Rack::MockRequest.new(Rails.application).get(path, "HTTP_HOST" => host).status }
      puts [ get.("zaiko.example.com", "/x"), get.("evil.example.com", "/x"), get.("10.0.0.1", "/api/v1/health") ].inspect
    RUBY
    Open3.capture2e({ "RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1", **env }, "bin/rails", "runner", script, chdir: Rails.root.to_s)
  end

  it "決めたホスト名だけを受け付ける。生存確認はどのホスト名でもよい" do
    output, = boot("APP_HOSTS" => "zaiko.example.com")
    expect(output.lines.last.chomp).to eq "[404, 403, 200]"
  end

  it "DB には、環境変数で渡した先へ、暗号化してつなぐ" do
    config = ActiveRecord::DatabaseConfigurations.new(ActiveSupport::ConfigurationFile.parse(Rails.root.join("config/database.yml")))
                                                 .configs_for(env_name: "production").sole.configuration_hash
    expect(config).to include(sslmode: "require", username: ENV.fetch("DB_USERNAME"), database: "zaiko_production")
  end

  it "ホスト名を決めていなければ起動しない。空やカンマだけでも同じ" do
    [ nil, " , " ].each do |hosts|
      output, status = boot("APP_HOSTS" => hosts)
      expect(status).not_to be_success
      expect(output).to include("APP_HOSTS を設定してください")
    end
  end
end
