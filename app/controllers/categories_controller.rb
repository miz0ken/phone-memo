class CategoriesController < ApplicationController
  def show
    # 非公開のサンプルは見つからない扱いにして、404を返す
    @category = Category.published.find(params[:id])
    @questions = @category.questions.includes(:choices)
  end
end
