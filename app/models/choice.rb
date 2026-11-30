class Choice < ApplicationRecord
  belongs_to :question

  validates :content, presence: true
  validates :sort_order, presence: true, numericality: { only_integer: true }
  validate :question_must_not_be_free_text

  private

  # 自由入力の質問には、選択肢を登録できない
  def question_must_not_be_free_text
    return unless question&.free_text?

    errors.add(:question, "が自由入力のため、選択肢を登録できません")
  end
end
