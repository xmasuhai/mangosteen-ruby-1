module RequestTestHelper
  # Sign in a user. # 已替换为在 `User` 模型中 `generate_auth_header` 方法
  # @param [Object] user Param documentation.
  # @return [Hash]
  def sign_in(user)
    post "/api/v1/session", params: { email: user.email, code: '123456' }
    json = JSON.parse response.body
    jwtString = json["jwt"]
    { "Authorization" => "Bearer #{jwtString}" }
  end

  # 生成两个用户；两个账目.
  # @return [Hash]
  def gen_2items_of_diff_users
    user1 = User.create email: '1@163.com'
    user2 = User.create email: '2@163.com'
    tag_ids = (0..1)
      .map{|i| Tag.create! name: "tag#{i}", sign: '😄', user_id: user1.id }
      .map(&:id)
    common_item_attr = {
      amount: 9100, happened_at: Time.now, kind: 'expenses',
      tags_id: tag_ids
    }
    item1 = { **common_item_attr, user_id: user1.id }
    item2 = { **common_item_attr, user_id: user2.id }
    { item1:, item2:, user1:, user2: }
  end

  # 生成一个用户的通用账目哈希.
  # @param [Object] custom_date_time Param documentation.
  # @return [Hash]
  def gen_common_item_attr(custom_date_time: Time.now)
    user = User.create email: '1@163.com'
    tag_ids = (0..1)
      .map{|i| Tag.create! name: "tag#{i}", sign: '😄', user_id: user.id }
      .map(&:id)
    common_item_attr = {
      amount: 9100, happened_at: custom_date_time, kind: 'expenses',
      user_id: user.id, tags_id: tag_ids
    }
    # item = Item.create amount: 100, happened_at: Time.new(2027, 1, 1, 0, 0, 0, "+00:00")
    # item = Item.create amount: 100, happened_at: Time.new(2027, 1, 1, 0, 0, 0, "Z")
    { user: , common_item_attr: }
  end

  # 更多其他方法
end
