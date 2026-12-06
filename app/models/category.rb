class Category < ApplicationRecord
  TITLE_MAX_LENGTH = 50
  SORT_ORDER_RANGE = 1..9999

  # 質問は並び順の小さい順。並び順が同じなら id の順にして、毎回同じ並びになるようにする（sorted と同じ考え方）
  has_many :questions, -> { order(:sort_order, :id) }, dependent: :destroy

  # validate: true で、「公開」「非公開」以外の値や空のときは無効になる（空のチェックもこれに含まれる）
  enum :visibility, { unpublished: 0, published: 1 }, validate: true

  # 公開状態の日本語。画面に表示するときに使う。フォームの選択肢もこの順に並ぶ
  VISIBILITY_LABELS = { "published" => "公開", "unpublished" => "非公開" }.freeze

  # sort_order の順に並べる。sort_order が同じときは id の順にして、毎回同じ並びになるようにする
  scope :sorted, -> { order(:sort_order, :id) }

  # タイトルは TOP でボタンの文字になるので、長すぎて見た目が崩れないように上限を決める
  validates :title, presence: true, length: { maximum: TITLE_MAX_LENGTH }
  # データベースの integer に入る数には上限があるので、範囲を決めておく（大きすぎる数で 500 エラーにならないように）
  validates :sort_order, presence: true,
                         numericality: {
                           only_integer: true,
                           greater_than_or_equal_to: SORT_ORDER_RANGE.min,
                           less_than_or_equal_to: SORT_ORDER_RANGE.max
                         }

  # フォームの公開状態の選択肢。[表示する日本語, 保存する値] の組にする（例：["公開", "published"]）
  def self.visibility_options
    VISIBILITY_LABELS.map { |value, label| [ label, value ] }
  end

  # 新しく作るサンプルの並び順の初めの値。いちばん大きい並び順の次にして、一覧の最後に来るようにする
  def self.next_sort_order
    (maximum(:sort_order) || 0) + 1
  end

  # 公開状態を日本語で返す（例：「公開」）
  # fetch を使うので、公開状態の種類を増やして VISIBILITY_LABELS に書き忘れると、エラーになって気づける
  def visibility_label
    VISIBILITY_LABELS.fetch(visibility)
  end
end
