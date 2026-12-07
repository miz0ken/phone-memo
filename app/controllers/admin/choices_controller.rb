# 管理画面の選択肢（Choice）を扱うコントローラー
class Admin::ChoicesController < Admin::BaseController
  # URL の question_id から「どの質問の選択肢か」を決める（浅いネスト）
  # ログインのチェックは ApplicationController にあって先に動くので、ログインしていない人には 404 ではなくログイン画面を出す
  before_action :set_question

  # 保存。入力が正しいかの判定（自由入力の質問には作れない、なども）は、Choice モデルのバリデーションに任せる
  def create
    # @question.choices.build ではなく Choice.new で作る。保存できなかったとき、一覧に混ざらないようにするため
    @choice = Choice.new(choice_params.merge(question: @question))

    if @choice.save
      redirect_to admin_question_path(@question), notice: "選択肢を追加しました"
    else
      # 質問詳細を出し直すので、詳細と同じように選択肢の一覧を読み込んでおく
      # 入力した内容とエラーは @choice が持っているので、フォームにそのまま出る（422）
      @choices = @question.choices.load
      render "admin/questions/show", status: :unprocessable_content
    end
  end

  private

  # URL の question_id から質問を探す。見つからないと ActiveRecord::RecordNotFound になり、Rails が 404 を返す
  def set_question
    @question = Question.find(params.expect(:question_id))
  end

  # フォームから受け取る項目を、内容と並び順の2つだけに絞る
  # question_id は入れない。フォームを書き換えて別の質問の id を送られても、URL の質問の選択肢として作るため
  def choice_params
    params.expect(choice: [ :content, :sort_order ])
  end
end
