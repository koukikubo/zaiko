require "rails_helper"

# API を足したときに、認証や権限の宣言を忘れたら落ちるテスト（脅威モデル E1）
RSpec.describe "すべての API の入口", type: :request do
  open_to_all = [ "health#show", "devices#create" ]
  for_devices = [ "login_staffs#index", "sessions#create" ]
  level_of = ->(controller, action) { "Api::V1::#{controller.camelize}Controller".constantize.access_levels[action.to_sym] }

  Rails.application.routes.routes.filter_map do |route|
    controller, action = route.defaults.values_at(:controller, :action)
    next unless controller&.start_with?("api/v1/")

    [ controller.delete_prefix("api/v1/"), action, route.verb.downcase, route.path.spec.to_s.sub("(.:format)", "").gsub(/:\w+/, "0") ]
  end.each do |controller, action, verb, path|
    next if open_to_all.include?("#{controller}##{action}")

    it "#{verb.upcase} #{path} は、誰ができるかを宣言し、ログインしていなければ 401" do
      level = level_of.(controller, action)
      expect(level).to be_in(for_devices.include?("#{controller}##{action}") ? [ :device ] : %i[session operator manager])

      public_send(verb, path, headers: { "Origin" => AuthenticationHelpers::ORIGIN })
      expect(response.status).to eq 401
    end

    if level_of.(controller, action) == :manager
      it "#{verb.upcase} #{path} は、入力担当がスタッフなら 403" do
        public_send(verb, path, headers: sign_in(create(:staff)))
        expect([ response.status, error_code ]).to eq [ 403, "forbidden" ]
      end
    end

    next unless path.include?("/0")

    it "#{verb.upcase} #{path} は、別の店舗のものを指すと 404（あることも教えない。I2・T2）" do
      other = create(controller.singularize)
      parent_id = other.try(:code_type_id) || other.id
      others_path = path.sub("code_types/0/", "code_types/#{parent_id}/").sub("/0", "/#{other.id}")
      # 形のまちがい（400）で先に断られないよう、どの操作にも合う本文を送る
      body = { password: "x", lines: [ { id: 1, supplier_item_id: 1, counted_quantity: 1, received_quantity: 1 } ] } unless verb == "get"

      public_send(verb, others_path, params: body, headers: sign_in(create(:staff, role: :manager)))
      expect([ response.status, error_code ]).to eq [ 404, "not_found" ]
    end
  end
end
