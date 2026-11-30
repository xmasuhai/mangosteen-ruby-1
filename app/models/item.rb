class Item < ApplicationRecord
  enum :kind, { expenses: 1, incomes: 2 }
  validates :amount, presence: true
  validates :tags_id, presence: true
  validates :happened_at, presence: true
  # validates :kind, presence: true # 默认值，不需要验证
end
