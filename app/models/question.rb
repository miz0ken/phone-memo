class Question < ApplicationRecord
  belongs_to :category
  has_many :choices, -> { order(:sort_order) }, dependent: :destroy

  enum :answer_type, { selection: 0, free_text: 1 }, validate: true

  validates :content, presence: true
  validates :answer_type, presence: true
  validates :required, inclusion: { in: [ true, false ] }
  validates :sort_order, presence: true, numericality: { only_integer: true }
  validate :cannot_change_to_free_text_with_choices

  private

  # 選択肢が残っている質問は、自由入力に変更できない
  def cannot_change_to_free_text_with_choices
    return unless will_save_change_to_answer_type? && free_text?
    return unless choices.exists?

    errors.add(:answer_type, "は選択肢が残っているため、自由入力に変更できません")
  end
end
