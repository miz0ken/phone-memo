# 管理画面のサンプル（Category）を扱うコントローラー
class Admin::CategoriesController < Admin::BaseController
  # URL の id でサンプルを探す処理は、使うアクションの前に動かす
  # ログインのチェックは ApplicationController にあって先に動くので、ログインしていない人には 404 ではなくログイン画面を出す
  before_action :set_category, only: %i[show edit update destroy]

  # サンプル一覧（/admin）。非公開のサンプルも含めて、すべてを並び順に表示する
  def index
    @categories = Category.sorted
  end

  # サンプル詳細。質問は Category の has_many に書いた並び順で取り出す
  # 表示するのは質問自身の項目だけなので、選択肢は読み込まない（SQL はサンプル1回・質問1回で、質問の数が増えても変わらない）
  # load で先に読み込んでおく。読み込む前にビューで any? を呼ぶと、「1件でもあるか」を別に SQL で聞いてしまうため
  def show
    @questions = @category.questions.load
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

  # 編集フォーム。@category は set_category で用意している
  def edit
  end

  # 更新。入力が正しいかの判定は、create と同じく Category モデルのバリデーションに任せる
  def update
    if @category.update(category_params)
      redirect_to admin_root_path, notice: "サンプルを更新しました"
    else
      # 保存できないときは、入力した内容とエラーを持ったままフォームを出し直す（422）
      render :edit, status: :unprocessable_content
    end
  end

  # 削除。中の質問と選択肢も、モデルの dependent: :destroy で一緒に消える
  def destroy
    # destroy! は、消せなかったときにエラーにする。消えていないのに「削除しました」と出さないため
    @category.destroy!
    # status: :see_other（303）で、移った先の一覧を GET で開くようにする（Turbo で削除したあとの決まった書き方）
    redirect_to admin_root_path, notice: "サンプルを削除しました", status: :see_other
  end

  private

  # URL の id からサンプルを探す。管理画面では非公開のサンプルも扱うので、published で絞らない
  # 見つからないと ActiveRecord::RecordNotFound になり、Rails が 404 を返す
  def set_category
    @category = Category.find(params.expect(:id))
  end

  # フォームから受け取る項目を、タイトル・公開状態・並び順の3つだけに絞る
  def category_params
    params.expect(category: [ :title, :visibility, :sort_order ])
  end
end
