class Item < ApplicationRecord
  enum :kind, { expenses: 1, incomes: 2 }
  validates :amount, presence: true
end
