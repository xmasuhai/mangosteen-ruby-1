class AddKindToItem < ActiveRecord::Migration[7.2]
  # 添加 kind 列.
  # @return [Object]
  def change
    add_column :items, :kind, :integer, default: 1, null: false
  end
end
