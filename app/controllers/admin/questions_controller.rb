# 管理画面の質問（Question）を扱うコントローラー
class Admin::QuestionsController < Admin::BaseController
  # 作るときは、URL の category_id から「どのサンプルの質問か」を決める
  # ログインのチェックは ApplicationController にあって先に動くので、ログインしていない人には 404 ではなくログイン画面を出す
  before_action :set_category, only: %i[new create]
  # 作ったあとの質問は、URL の id だけで探す（浅いネスト）。削除・詳細を作ったら only: に足す
  before_action :set_question, only: %i[edit update]

  # 作成フォーム。並び順には、そのサンプルの質問の最後に来る数を初めから入れておく
  # 種類（選択式）と必須（任意）の初めの値は、Question モデルに書いてある
  def new
    @question = @category.questions.build(sort_order: @category.questions.next_sort_order)
  end

  # 保存。入力が正しいかの判定は、Question モデルのバリデーションに任せる
  def create
    @question = @category.questions.build(question_params)

    if @question.save
      redirect_to admin_category_path(@category), notice: "質問を追加しました"
    else
      # 保存できないときは、入力した内容とエラーを持ったままフォームを出し直す（422）
      render :new, status: :unprocessable_content
    end
  end

  # 編集フォーム。@question は set_question で用意している
  def edit
  end

  # 更新。入力が正しいかの判定は、Question モデルのバリデーションに任せる
  # 選択肢が残っている質問を自由入力に変えようとしたときも、モデルのチェックで保存されずにエラーになる
  def update
    if @question.update(question_params)
      # URL にサンプルの id がないので、戻り先は質問が持っているサンプルから決める
      redirect_to admin_category_path(@question.category), notice: "質問を更新しました"
    else
      # 保存できないときは、入力した内容とエラーを持ったままフォームを出し直す（422）
      render :edit, status: :unprocessable_content
    end
  end

  private

  # URL の category_id からサンプルを探す。見つからないと ActiveRecord::RecordNotFound になり、Rails が 404 を返す
  def set_category
    @category = Category.find(params.expect(:category_id))
  end

  # URL の id から質問を探す。見つからないと ActiveRecord::RecordNotFound になり、Rails が 404 を返す
  def set_question
    @question = Question.find(params.expect(:id))
  end

  # フォームから受け取る項目を4つだけに絞る
  # category_id は入れない。フォームを書き換えて別のサンプルの id を送られても、URL のサンプルの質問として作るため
  def question_params
    params.expect(question: [ :content, :answer_type, :required, :sort_order ])
  end
end
