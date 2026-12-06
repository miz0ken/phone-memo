class Category < ApplicationRecord
  has_many :questions, -> { order(:sort_order) }, dependent: :destroy

  enum :visibility, { unpublished: 0, published: 1 }, validate: true

  # 公開状態の日本語。画面に表示するときに使う
  VISIBILITY_LABELS = { "unpublished" => "非公開", "published" => "公開" }.freeze

  # sort_order の順に並べる。sort_order が同じときは id の順にして、毎回同じ並びになるようにする
  scope :sorted, -> { order(:sort_order, :id) }

  validates :title, presence: true
  validates :visibility, presence: true
  validates :sort_order, presence: true, numericality: { only_integer: true }

  # 公開状態を日本語で返す（例：「公開」）
  # fetch を使うので、公開状態の種類を増やして VISIBILITY_LABELS に書き忘れると、エラーになって気づける
  def visibility_label
    VISIBILITY_LABELS.fetch(visibility)
  end
end
