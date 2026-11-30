class Category < ApplicationRecord
  has_many :questions, -> { order(:sort_order) }, dependent: :destroy

  enum :visibility, { unpublished: 0, published: 1 }, validate: true

  validates :title, presence: true
  validates :visibility, presence: true
  validates :sort_order, presence: true, numericality: { only_integer: true }
end
