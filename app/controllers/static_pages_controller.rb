class StaticPagesController < ApplicationController
  # TOPは誰でも見られるように、ログインなしで開けるようにする
  allow_unauthenticated_access

  def top
    # 公開中のサンプルだけを、並び順どおりに取り出す
    @categories = Category.published.sorted
  end
end
