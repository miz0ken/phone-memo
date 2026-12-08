require "rails_helper"

# 管理者の流れ：ログインしないで管理画面を開くとログイン画面に移り、ログインするとサンプル一覧が出る
# パスワードが違うときなどの細かい確認は spec/requests/sessions_spec.rb にある
RSpec.describe "管理画面へのログイン", type: :system do
  it "ログインしていないと管理画面に入れずログイン画面に移り、ログインするとサンプル一覧が出る" do
    user = create(:user)

    visit admin_root_path

    expect(page).to have_current_path(new_session_path)
    expect(page).to have_css("h1", text: "管理者ログイン")
    expect(page).to have_no_css("h1", text: "サンプル一覧")

    # ヘルパー（sign_in_with_form）を使わず、ログイン画面で入力するところをそのまま書く
    fill_in "メールアドレス", with: user.email_address
    fill_in "パスワード", with: "password"
    click_button "ログイン"

    expect(page).to have_current_path(admin_root_path)
    expect(page).to have_css("h1", text: "サンプル一覧")
  end
end
