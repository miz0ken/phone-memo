require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let(:user) { create(:user) }

  describe "GET /session/new" do
    it "ログイン画面が表示され、パスワードリセットへのリンクはない" do
      get new_session_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("管理者ログイン")
      expect(response.body).not_to include("パスワードを忘れ", "/passwords")
    end
  end

  describe "POST /session（ログイン）" do
    it "正しいメールアドレスとパスワードなら、ログインして管理画面トップへ移る" do
      sign_in_as(user)

      expect(response).to redirect_to(admin_root_path)
      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("管理画面")
    end

    it "パスワードが違うと、ログイン画面に戻ってエラーが表示される" do
      sign_in_as(user, password: "wrong")

      expect(response).to redirect_to(new_session_path)
      follow_redirect!
      expect(response.body).to include("メールアドレスかパスワードが違います。")

      # ログインできていないので、管理画面は開けない
      get admin_root_path
      expect(response).to redirect_to(new_session_path)
    end

    it "ログインする前に管理画面を開こうとしていたら、ログイン後はその画面へ移る" do
      get admin_root_path
      sign_in_as(user)

      expect(response).to redirect_to(admin_root_url)
    end
  end

  describe "DELETE /session（ログアウト）" do
    it "ログアウトするとTOPへ移り、そのあと管理画面を開くとログイン画面へ移る" do
      sign_in_as(user)

      delete session_path

      expect(response).to redirect_to(root_path)
      expect(response).to have_http_status(:see_other)

      get admin_root_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  it "パスワードリセットの画面はない" do
    get "/passwords/new"

    expect(response).to have_http_status(:not_found)
  end
end
