class Question < ApplicationRecord
  belongs_to :category
  has_many :choices, -> { order(:sort_order) }, dependent: :destroy

  enum :answer_type, { selection: 0, free_text: 1 }, validate: true

  validates :content, presence: true
  validates :answer_type, presence: true
  validates :required, inclusion: { in: [ true, false ] }
  validates :sort_order, presence: true, numericality: { only_integer: true }
  validate :cannot_change_to_free_text_with_choices

  # 質問の種類の日本語。画面に表示するときに使う（質問の追加フォームの選択肢にも使える）
  ANSWER_TYPE_LABELS = { "selection" => "選択式", "free_text" => "自由入力" }.freeze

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
