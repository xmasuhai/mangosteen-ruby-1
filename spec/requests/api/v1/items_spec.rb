require 'rails_helper'

RSpec.describe "Api::V1::Items", type: :request do
  describe "获取账目列表（分页）" do
    it "分页验证（未登录）获取账目列表" do
      gen_2items_of_diff_users => { item1:, item2: }
      11.times do Item.create item1 end
      5.times do Item.create item2 end
      get '/api/v1/items'
      expect(response).to have_http_status :unauthorized
    end
    it "分页验证（已登录）获取账目列表" do
      gen_2items_of_diff_users => { item1:, item2:, user1: }
      11.times do Item.create item1 end
      5.times do Item.create item2 end

      # 不传 page 参数
      get '/api/v1/items', headers: user1.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 10
      expect(json['pager']['count']).to eq 11

      # page=2
      get '/api/v1/items?page=2', headers: user1.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 11
    end
    it "获取账目列表-按日期筛选" do
      gen_common_item_attr => { user: , common_item_attr: }
      itemObj1 = { **common_item_attr, created_at: Time.now - 1.day }
      itemObj2 = { **common_item_attr, created_at: Time.now + 1.day }
      itemObj3 = { **common_item_attr, created_at: Time.now + 1.month }
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2
      item3 = Item.create itemObj3

      get '/api/v1/items', params: { created_after: Time.now - 2.day, created_before: Time.now + 2.day },
        headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body

      expect(json['resources'].size).to eq 2
      expect(json['pager']['count']).to eq 3
      expect(json['resources'][0]['id']).to eq item1.id
      expect(json['resources'][1]['id']).to eq item2.id
      expect(json['resources'][0]['id']).not_to eq item2.id
      expect(json['resources'][0]['id']).not_to eq item3.id
    end
    it "获取账目列表-按日期筛选（边界条件：时区）" do
      gen_common_item_attr(custom_date_time: Time.now) => { user: , common_item_attr: }
      item = Item.create common_item_attr
      get '/api/v1/items',
        params: { created_after: Time.now - 1.day, created_before: Time.now + 1.day },
        headers: user.generate_auth_header

      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 1
      expect(json['resources'][0]['id']).to eq item.id
    end
    it "获取账目列表-按日期筛选（边界条件：开始日期范围未传参完整）" do
      gen_common_item_attr(custom_date_time: Time.now) => { user: , common_item_attr: }
      itemObj1 = { **common_item_attr, created_at: Time.now + 1.day }
      itemObj2 = { **common_item_attr, created_at: Time.now - 2.day }
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2

      get '/api/v1/items',
        headers: user.generate_auth_header,
        params: { created_after: Time.now - 1.day }
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 2
      expect(json['resources'][0]['id']).to eq item1.id
      expect(json['resources'][0]['id']).not_to eq item2.id
    end
    it "获取账目列表-按日期筛选（边界条件：结束日期范围未传参完整）" do
      gen_common_item_attr(custom_date_time: Time.now) => { user: , common_item_attr: }
      itemObj1 = { **common_item_attr, created_at: Time.now - 1.day }
      itemObj2 = { **common_item_attr, created_at: Time.now + 2.day }
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2

      get '/api/v1/items',
        headers: user.generate_auth_header,
        params: { created_before: Time.now + 1.day }
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['resources'][0]['id']).to eq item1.id
      expect(json['resources'][0]['id']).not_to eq item2.id
    end
  end

  describe "创建账目" do
    it "未登录创建" do
      post '/api/v1/items', params: { amount: 99, tags_id: [1, 2], happened_at: Time.now, kind: 'expense' }
      expect(response).to have_http_status :unauthorized
    end

    it "登录后创建" do
      user = User.create email: '1@163.com'
      tag1 = Tag.create name: 'tag1', sign: '🍎', user_id: user.id
      tag2 = Tag.create name: 'tag2', sign: '🍊', user_id: user.id
      expect {
        post '/api/v1/items',
          headers: user.generate_auth_header,
          params: { amount: 99, tags_id: [tag1.id, tag2.id],
            happened_at: "2027-01-01T00:00:00+08:00", kind: 'expense' }
      }.to change { Item.count }.by 1
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resource']['id']).to be_an(Numeric)
      expect(json['resource']['amount']).to eq 99
      expect(json['resource']['user_id']).to eq user.id
      expect(json['resource']['tags_id']).to eq [tag1.id, tag2.id]
      expect(json['resource']['happened_at']).to eq "2026-12-31T16:00:00.000Z"
    end

    it "登录后创建其他用户标签的账目" do
      user = User.create email: '1@163.com'
      another_user = User.create email: '2@163.com'
      tag1 = Tag.create name: 'tag1', sign: '🍎', user_id: user.id
      tag2 = Tag.create name: 'tag2', sign: '🍊', user_id: another_user.id
      post '/api/v1/items',
        headers: user.generate_auth_header,
        params: {
          amount: 99,
          tags_id: [tag1.id, tag2.id],
          happened_at: "2027-01-01T00:00:00+08:00",
          kind: 'expense'    }
      expect(response).to have_http_status :forbidden
      json = JSON.parse response.body
      expect(json["errors"][0]).to eq "Tags 不属于当前用户"
    end

    it "登录后创建时必填 amount、tags_id、happened_at" do
      user = User.create email: '1@163.com'
      post '/api/v1/items',
        headers: user.generate_auth_header, params: {}
      expect(response).to have_http_status :unprocessable_content # 422
      json = JSON.parse response.body
      expect(json['errors']['amount'][0]).to eq "can't be blank"
      expect(json['errors']['tags_id'][0]).to eq "can't be blank"
      expect(json['errors']['happened_at'][0]).to eq "can't be blank"
    end
  end

  describe "统计账目数据" do
    it "按北京时间的秒汇总并按时间排序，同时保留用户、类型和时间筛选" do
      user = User.create! email: 'summary@example.com'
      other_user = User.create! email: 'other@example.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      other_tag = Tag.create! name: 'tag2', sign: '🍊', user_id: other_user.id
      Item.create! kind: 'expenses', amount: 40, happened_at: '2024-01-01T16:00:01.100Z', user_id: user.id, tags_id: [tag.id]
      Item.create! kind: 'expenses', amount: 10, happened_at: '2024-01-01T15:59:59.100Z', user_id: user.id, tags_id: [tag.id]
      Item.create! kind: 'expenses', amount: 20, happened_at: '2024-01-01T15:59:59.900Z', user_id: user.id, tags_id: [tag.id]
      Item.create! kind: 'expenses', amount: 500, happened_at: '2024-01-01T15:59:58Z', user_id: user.id, tags_id: [tag.id]
      Item.create! kind: 'incomes', amount: 500, happened_at: '2024-01-01T15:59:59Z', user_id: user.id, tags_id: [tag.id]
      Item.create! kind: 'expenses', amount: 500, happened_at: '2024-01-01T15:59:59Z', user_id: other_user.id, tags_id: [other_tag.id]

      get '/api/v1/items/summary', headers: user.generate_auth_header, params: {
        kind: 'expenses', group_by: 'happened_at',
        happened_at_after: '2024-01-01T15:59:59Z', happened_at_before: '2024-01-01T16:00:02Z'
      }

      expect(response).to have_http_status :ok
      expect(JSON.parse(response.body)).to eq(
        'group' => [
          { 'happened_at' => '2024-01-01T23:59:59+08:00', 'amount' => 30 },
          { 'happened_at' => '2024-01-02T00:00:01+08:00', 'amount' => 40 }
        ],
        'total' => { 'amount' => 70 }
      )
    end

    it "保留任意分组字段名称及其原有的首次出现顺序" do
      user = User.create! email: 'summary@example.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      Item.create! kind: 'expenses', amount: 40, happened_at: '2024-01-02T00:00:00Z', user_id: user.id, tags_id: [tag.id]
      Item.create! kind: 'expenses', amount: 10, happened_at: '2024-01-01T00:00:00Z', user_id: user.id, tags_id: [tag.id]
      field = "date' or 1=1 --"

      get '/api/v1/items/summary', headers: user.generate_auth_header, params: { kind: 'expenses', group_by: field }

      expect(response).to have_http_status :ok
      expect(JSON.parse(response.body)['group']).to eq([
        { field => '2024-01-02T08:00:00+08:00', 'amount' => 40 },
        { field => '2024-01-01T08:00:00+08:00', 'amount' => 10 }
      ])
    end

    it "无匹配账目时返回空分组和零总额" do
      user = User.create! email: 'summary@example.com'
      get '/api/v1/items/summary', headers: user.generate_auth_header, params: { kind: 'expenses', group_by: 'happened_at' }

      expect(response).to have_http_status :ok
      expect(JSON.parse(response.body)).to eq('group' => [], 'total' => { 'amount' => 0 })
    end

    it "按北京时间夏令时转换后的相同秒合并" do
      user = User.create! email: 'summary@example.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      Item.create! kind: 'expenses', amount: 10, happened_at: '1991-09-14T16:30:00Z', user_id: user.id, tags_id: [tag.id]
      Item.create! kind: 'expenses', amount: 20, happened_at: '1991-09-14T17:30:00Z', user_id: user.id, tags_id: [tag.id]

      get '/api/v1/items/summary', headers: user.generate_auth_header, params: { kind: 'expenses', group_by: 'happened_at' }

      expect(response).to have_http_status :ok
      expect(JSON.parse(response.body)['group']).to eq([{ 'happened_at' => '1991-09-15T01:30:00+08:00', 'amount' => 30 }])
    end

    it "保留缺省和与金额重名的分组字段的原有行为" do
      user = User.create! email: 'summary@example.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      Item.create! kind: 'expenses', amount: 10, happened_at: '2024-01-01T00:00:00Z', user_id: user.id, tags_id: [tag.id]

      get '/api/v1/items/summary', headers: user.generate_auth_header, params: { kind: 'expenses' }
      expect(JSON.parse(response.body)['group']).to eq([{ '' => '2024-01-01T08:00:00+08:00', 'amount' => 10 }])

      get '/api/v1/items/summary', headers: user.generate_auth_header, params: { kind: 'expenses', group_by: 'amount' }
      expect(JSON.parse(response.body)['group']).to eq([{ 'amount' => 10 }])
    end

    it "按天分组" do
      user = User.create email: '1@163.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      happened_at_1 = Time.now - 6.day
      happened_at_2 = Time.now - 3.day
      happened_at_3 = Time.now - 2.day
      Item.create! kind: "expenses", amount: 100, happened_at: happened_at_1,
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 200, happened_at: happened_at_1,
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 100, happened_at: happened_at_2,
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 200, happened_at: happened_at_2,
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 100, happened_at: happened_at_3,
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 200, happened_at: happened_at_3,
        user_id: user.id, tags_id: [tag.id]

      get '/api/v1/items/summary',
        headers: user.generate_auth_header,
        params: {
          kind: 'expenses',
          group_by: 'happened_at',
          happened_after: Time.now - 7.day,
          happened_before: Time.now + 1.day
        }
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['group'].size).to eq 3
      expect(json['group'][0]['happened_at']).to eq happened_at_1.in_time_zone("Asia/Shanghai").iso8601
      expect(json['group'][0]['amount']).to eq 300
      expect(json['group'][1]['happened_at']).to eq happened_at_2.in_time_zone("Asia/Shanghai").iso8601
      expect(json['group'][1]['amount']).to eq 300
      expect(json['group'][2]['happened_at']).to eq happened_at_3.in_time_zone("Asia/Shanghai").iso8601
      expect(json['group'][2]['amount']).to eq 300
      expect(json['total']['amount']).to eq 900
    end
  end

  # TODO: 添加更多测试用例
end
