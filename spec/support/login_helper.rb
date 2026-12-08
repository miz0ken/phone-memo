# request spec でログインするための手助け。実際のログイン画面と同じ POST /session を送る
module LoginHelper
  def sign_in_as(user, password: "password")
    post session_path, params: { email_address: user.email_address, password: password }
  end
end

# system spec でログインするための手助け。ログイン画面を開いて、入力してボタンを押す
# system spec では post が使えない（画面を操作してログインしないと、開いている画面のログイン状態にならない）ので、別に用意する
module SystemLoginHelper
  def sign_in_with_form(user, password: "password")
    visit new_session_path
    fill_in "メールアドレス", with: user.email_address
    fill_in "パスワード", with: password
    click_button "ログイン"
  end
end

RSpec.configure do |config|
  config.include LoginHelper, type: :request
  config.include SystemLoginHelper, type: :system
end
