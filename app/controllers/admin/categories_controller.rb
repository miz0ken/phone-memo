# 管理画面のサンプル（Category）を扱うコントローラー
class Admin::CategoriesController < Admin::BaseController
  # サンプル一覧（/admin）。非公開のサンプルも含めて、すべてを並び順に表示する
  def index
    @categories = Category.sorted
  end
end
