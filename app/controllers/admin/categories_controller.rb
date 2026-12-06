# 管理画面のサンプル（Category）を扱うコントローラー
class Admin::CategoriesController < Admin::BaseController
  # サンプル一覧（/admin）。非公開のサンプルも含めて、すべてを並び順に表示する
  def index
    @categories = Category.sorted
  end

  # 作成フォーム。並び順には、一覧の最後に来る数を初めから入れておく（公開状態は DB の初めの値で「公開」になる）
  def new
    @category = Category.new(sort_order: Category.next_sort_order)
  end

  # 保存。入力が正しいかの判定は、Category モデルのバリデーションに任せる
  def create
    @category = Category.new(category_params)

    if @category.save
      redirect_to admin_root_path, notice: "サンプルを作成しました"
    else
      # 保存できないときは、入力した内容とエラーを持ったままフォームを出し直す
      # status: :unprocessable_content（422）は「送られた内容に問題があった」という意味。Turbo はこれを見て画面を出し直す
      # 以前は :unprocessable_entity という名前だったが、古い名前になったので新しい名前を使う
      render :new, status: :unprocessable_content
    end
  end

  private

  # フォームから受け取る項目を、タイトル・公開状態・並び順の3つだけに絞る
  def category_params
    params.expect(category: [ :title, :visibility, :sort_order ])
  end
end
