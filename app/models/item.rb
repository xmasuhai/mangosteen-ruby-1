class Item < ApplicationRecord
  enum :kind, { expenses: 1, incomes: 2 }
  validates :amount, presence: true
  validates :tags_id, presence: true
  validates :happened_at, presence: true
  validates :kind, presence: true

  validate :check_tags_id_belong_to_user
  # 检查 tags_id 是否属于当前用户.
  # @return [Object?]
  def check_tags_id_belong_to_user
    all_tag_ids_of_current_user = Tag
      .where(user_id: self.user_id)
      .map(&:id)
    if self.tags_id & all_tag_ids_of_current_user != self.tags_id
      # self.errors.add :tags_id, "tags_id must belong to user"
      self.errors.add :tags_id, "不属于当前用户"
    end
  end

  # 其他更多校验
end
