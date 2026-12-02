class Category < ApplicationRecord
  has_many :questions, -> { order(:sort_order) }, dependent: :destroy

  enum :visibility, { unpublished: 0, published: 1 }, validate: true

  # sort_order の順に並べる。sort_order が同じときは id の順にして、毎回同じ並びになるようにする
  scope :sorted, -> { order(:sort_order, :id) }

  validates :title, presence: true
  validates :visibility, presence: true
  validates :sort_order, presence: true, numericality: { only_integer: true }
end
