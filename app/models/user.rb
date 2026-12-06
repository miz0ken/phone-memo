class User < ApplicationRecord
  # パスワードを暗号化して password_digest に保存する。作るときのパスワード必須・72バイトまで・確認用との一致もチェックする
  has_secure_password
  has_many :sessions, dependent: :destroy

  # 前後の空白を取り、小文字にそろえる。バリデーションより先に動くので、空白だけなら空として扱われる
  normalizes :email_address, with: ->(e) { e.strip.downcase }

  # presence：空の文字や空白だけを止める（DB の null: false は nil しか止めないため）
  # uniqueness：重複をエラー文で知らせる。DB の一意インデックスも残して、同時に登録されたときの最後の守りにする
  # format：ブラウザの type="email" とほぼ同じ、Ruby に入っているメールアドレスの形のチェック
  validates :email_address, presence: true,
                            uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }
end
