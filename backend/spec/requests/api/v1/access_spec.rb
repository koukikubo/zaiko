require "rails_helper"

# API を足したときに、認証や権限の宣言を忘れたら落ちるテスト（脅威モデル E1）
RSpec.describe "すべての API の入口", type: :request do
  open_to_all = [ "health#show", "devices#create" ]
  for_devices = [ "login_staffs#index", "sessions#create" ]

  Rails.application.routes.routes.filter_map do |route|
    controller, action = route.defaults.values_at(:controller, :action)
    next unless controller&.start_with?("api/v1/")

    [ controller.delete_prefix("api/v1/"), action, route.verb.downcase, route.path.spec.to_s.sub("(.:format)", "").gsub(/:\w+/, "0") ]
  end.each do |controller, action, verb, path|
    next if open_to_all.include?("#{controller}##{action}")

    it "#{verb.upcase} #{path} は、誰ができるかを宣言し、ログインしていなければ 401" do
      level = "Api::V1::#{controller.camelize}Controller".constantize.access_levels[action.to_sym]
      expect(level).to be_in(for_devices.include?("#{controller}##{action}") ? [ :device ] : %i[session operator manager])

      public_send(verb, path, headers: { "Origin" => AuthenticationHelpers::ORIGIN })
      expect(response.status).to eq 401
    end
  end
end
