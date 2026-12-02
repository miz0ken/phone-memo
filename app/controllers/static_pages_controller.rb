class StaticPagesController < ApplicationController
  def top
    # 公開中のサンプルだけを、並び順どおりに取り出す
    @categories = Category.published.sorted
  end
end
