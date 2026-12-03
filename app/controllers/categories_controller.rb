class CategoriesController < ApplicationController
  # 聞き取り画面は誰でも使えるように、ログインなしで開けるようにする
  allow_unauthenticated_access

  def show
    # 非公開のサンプルは見つからない扱いにして、404を返す
    @category = Category.published.find(params[:id])
    @questions = @category.questions.includes(:choices)
  end
end
