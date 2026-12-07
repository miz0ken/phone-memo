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

  # 削除の前に、消してよいかを確かめる。消してはいけないときは、削除を止める
  # unless: :destroyed_by_association で、質問やサンプルを消して一緒に消えるときは確かめない
  # （確かめると、公開中のサンプルの必須の質問で選択肢が1件のとき、質問もサンプルも消せなくなるため）
  before_destroy :ensure_destroyable, unless: :destroyed_by_association

  # 新しく作る選択肢の並び順の初めの値。いちばん大きい並び順の次にする
  # question.choices.next_sort_order と呼ぶと、その質問の選択肢の中だけで探す
  def self.next_sort_order
    (maximum(:sort_order) || 0) + 1
  end

  # 削除してよいかを返す
  # 「サンプルが公開中」「質問が必須」「この選択肢がその質問の最後の1件」の3つが全部そろったときだけ false
  # 消してしまうと、公開中の聞き取り画面で、必須なのに何も選べない質問ができてしまうため
  def destroyable?
    !(question.category.published? && question.required? && last_choice_of_question?)
  end

  private

  # その質問に、この選択肢のほかに選択肢がないかを返す。「ほかにあるか」を exists? で聞くので、SQL は1回
  def last_choice_of_question?
    !question.choices.where.not(id: id).exists?
  end

  # 削除してはいけないときは、理由を errors に入れて、throw :abort で削除を止める
  # 止めると destroy は false を返すので、コントローラーは if で受け取れる
  # 選択肢の項目に付くエラーではないので :base に入れる（項目名が付かず、文がそのまま出る）
  def ensure_destroyable
    return if destroyable?

    errors.add(:base, "公開中のサンプルの必須の質問なので、最後の選択肢は削除できません。先にほかの選択肢を追加するか、質問を任意にするか、サンプルを非公開にしてください")
    throw :abort
  end

  # 自由入力の質問には、選択肢を登録できない
  def question_must_not_be_free_text
    return unless question&.free_text?

    errors.add(:question, "が自由入力のため、選択肢を登録できません")
  end
end
