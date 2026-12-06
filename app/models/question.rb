class Question < ApplicationRecord
  CONTENT_MAX_LENGTH = 100
  SORT_ORDER_RANGE = 1..9999

  belongs_to :category
  has_many :choices, -> { order(:sort_order) }, dependent: :destroy

  # validate: true で、「選択式」「自由入力」以外の値や空のときは無効になる（空のチェックもこれに含まれる）
  # default: :selection で、新しく作るときは初めから「選択式」にする
  enum :answer_type, { selection: 0, free_text: 1 }, validate: true, default: :selection

  # 新しく作るときは、初めは「任意」（必須のチェックなし）にする
  attribute :required, default: false

  # 質問文は聞き取り画面の見出しになるので、長すぎないように上限を決める
  validates :content, presence: true, length: { maximum: CONTENT_MAX_LENGTH }
  validates :required, inclusion: { in: [ true, false ] }
  # データベースの integer に入る数には上限があるので、範囲を決めておく（Category と同じ）
  validates :sort_order, presence: true,
                         numericality: {
                           only_integer: true,
                           greater_than_or_equal_to: SORT_ORDER_RANGE.min,
                           less_than_or_equal_to: SORT_ORDER_RANGE.max
                         }
  validate :cannot_change_to_free_text_with_choices

  # 質問の種類の日本語。画面に表示するときに使う。フォームの選択肢もこの順に並ぶ
  ANSWER_TYPE_LABELS = { "selection" => "選択式", "free_text" => "自由入力" }.freeze

  # フォームの種類の選択肢。[表示する日本語, 保存する値] の組にする（例：["選択式", "selection"]）
  def self.answer_type_options
    ANSWER_TYPE_LABELS.map { |value, label| [ label, value ] }
  end

  # 新しく作る質問の並び順の初めの値。いちばん大きい並び順の次にする
  # category.questions.next_sort_order と呼ぶと、そのサンプルの質問の中だけで探す
  def self.next_sort_order
    (maximum(:sort_order) || 0) + 1
  end

  # 質問の種類を日本語で返す（例：「選択式」）
  # fetch を使うので、種類を増やして ANSWER_TYPE_LABELS に書き忘れると、エラーになって気づける
  def answer_type_label
    ANSWER_TYPE_LABELS.fetch(answer_type)
  end

  # 必須かどうかを日本語で返す。必須なら「必須」、そうでなければ「任意」
  def required_label
    required? ? "必須" : "任意"
  end

  private

  # 選択肢が残っている質問は、自由入力に変更できない
  def cannot_change_to_free_text_with_choices
    return unless will_save_change_to_answer_type? && free_text?
    return unless choices.exists?

    errors.add(:answer_type, "は選択肢が残っているため、自由入力に変更できません")
  end
end
