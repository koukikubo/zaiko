# Request Spec で、登録した端末・ログイン中の状態を作る
module AuthenticationHelpers
  ORIGIN = "http://localhost:3001"

  def use_device(device)
    cookies[Authentication::DEVICE_COOKIE] = device.token
    device
  end

  # ログインした状態にして、書き込みに要るヘッダーを返す
  def sign_in(staff, device: create(:device, store: staff.store))
    use_device(device)
    session = Session.start!(device:, staff:, now: Time.current)
    cookies[Authentication::SESSION_COOKIE] = session.token
    { "Origin" => ORIGIN, "X-CSRF-Token" => session.csrf_token }
  end

  def error_code = response.parsed_body.dig("error", "code")
end

RSpec.configure { |config| config.include AuthenticationHelpers, type: :request }
