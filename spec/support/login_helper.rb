# request spec でログインするための手助け。実際のログイン画面と同じ POST /session を送る
module LoginHelper
  def sign_in_as(user, password: "password")
    post session_path, params: { email_address: user.email_address, password: password }
  end
end

RSpec.configure do |config|
  config.include LoginHelper, type: :request
end
