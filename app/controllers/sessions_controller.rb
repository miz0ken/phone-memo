class SessionsController < ApplicationController
  # ログイン画面とログイン処理は、ログインしていない人が使うので外す（ログアウトはログイン中だけ使える）
  allow_unauthenticated_access only: %i[ new create ]
  # 同じ人がパスワードを何回も試せないように、ログイン処理は3分間に10回までにする
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "ログインの回数が多すぎます。しばらくしてからやり直してください。" }

  def new
  end

  def create
    # メールアドレスとパスワードが合っているかの判定は、User モデル（has_secure_password）に任せる
    if user = User.authenticate_by(params.permit(:email_address, :password))
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: "メールアドレスかパスワードが違います。"
    end
  end

  def destroy
    terminate_session
    # ログアウト後はTOPへ移る。status: :see_other（303）で、移った先を GET で開くようにする
    redirect_to root_path, status: :see_other
  end
end
