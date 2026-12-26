# Request Spec で、登録した端末・ログイン中の状態を作る
module AuthenticationHelpers
  def use_device(device)
    cookies[Authentication::DEVICE_COOKIE] = device.token
    device
  end

  def error_code = response.parsed_body.dig("error", "code")
end

RSpec.configure { |config| config.include AuthenticationHelpers, type: :request }
