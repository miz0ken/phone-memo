class Choice < ApplicationRecord
  # 選択肢は聞き取り画面でボタンの文字になるので、サンプルのタイトルと同じく50文字までにする
  CONTENT_MAX_LENGTH = 50
  SORT_ORDER_RANGE = 1..9999

  belongs_to :question

  validates :content, presence: true, length: { maximum: CONTENT_MAX_LENGTH }
  # データベースの integer に入る数には上限があるので、範囲を決めておく（Question と同じ）
  validates :sort_order, presence: true,
                         numericality: {
                           only_integer: true,
                           greater_than_or_equal_to: SORT_ORDER_RANGE.min,
                           less_than_or_equal_to: SORT_ORDER_RANGE.max
                         }
  validate :question_must_not_be_free_text

  # 新しく作る選択肢の並び順の初めの値。いちばん大きい並び順の次にする
  # question.choices.next_sort_order と呼ぶと、その質問の選択肢の中だけで探す
  def self.next_sort_order
    (maximum(:sort_order) || 0) + 1
  end

  private

  # 自由入力の質問には、選択肢を登録できない
  def question_must_not_be_free_text
    return unless question&.free_text?

    errors.add(:question, "が自由入力のため、選択肢を登録できません")
  end
end
