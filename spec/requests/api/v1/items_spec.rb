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
      itemObj1 = { **common_item_attr, happened_at: Time.now - 1.day }
      itemObj2 = { **common_item_attr, happened_at: Time.now + 1.day }
      itemObj3 = { **common_item_attr, happened_at: Time.now + 1.month }
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2
      item3 = Item.create itemObj3

      get '/api/v1/items', params: { happened_after: Time.now - 2.day, happened_before: Time.now + 2.day },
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
        params: { happened_after: Time.now - 1.day, happened_before: Time.now + 1.day },
        headers: user.generate_auth_header

      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 1
      expect(json['resources'][0]['id']).to eq item.id
    end
    it "获取账目列表-按日期筛选（边界条件：开始日期范围未传参完整）" do
      gen_common_item_attr(custom_date_time: Time.now) => { user: , common_item_attr: }
      itemObj1 = { **common_item_attr, happened_at: Time.now + 1.day }
      itemObj2 = { **common_item_attr, happened_at: Time.now - 2.day }
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2

      get '/api/v1/items',
        headers: user.generate_auth_header,
        params: { happened_after: Time.now - 1.day }
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 2
      expect(json['resources'][0]['id']).to eq item1.id
      expect(json['resources'][0]['id']).not_to eq item2.id
    end
    it "获取账目列表-按日期筛选（边界条件：结束日期范围未传参完整）" do
      gen_common_item_attr(custom_date_time: Time.now) => { user: , common_item_attr: }
      itemObj1 = { **common_item_attr, happened_at: Time.now - 1.day }
      itemObj2 = { **common_item_attr, happened_at: Time.now + 2.day }
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2

      get '/api/v1/items',
        headers: user.generate_auth_header,
        params: { happened_before: Time.now + 1.day }
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['resources'][0]['id']).to eq item1.id
      expect(json['resources'][0]['id']).not_to eq item2.id
    end
  end

  describe "账目列表响应中的 summary 汇总字段" do
    it "已登录时，summary 反映当前页账目的收支汇总，balance = expenses - incomes" do
      user = User.create email: '1@163.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id

      Item.create! kind: "expenses", amount: 100, happened_at: (Time.now - 2.day),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 200, happened_at: (Time.now - 2.day),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "incomes", amount: 500, happened_at: (Time.now - 2.day),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "incomes", amount: 1000, happened_at: (Time.now - 2.day),
        user_id: user.id, tags_id: [tag.id]

      get '/api/v1/items', headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body

      expect(json['summary']['expenses']).to eq 300
      expect(json['summary']['incomes']).to eq 1500
      expect(json['summary']['balance']).to eq(-1200)
    end

    it "未登录时返回 401，且不包含 summary" do
      get '/api/v1/items'
      expect(response).to have_http_status :unauthorized
      json = JSON.parse response.body
      expect(json['summary']).to be_nil
    end

    it "按日期筛选后，summary 仅反映筛选范围内的账目" do
      user = User.create email: '1@163.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id

      Item.create! kind: "expenses", amount: 100, happened_at: (Time.now - 2.day),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 999, happened_at: (Time.now + 2.day),
        user_id: user.id, tags_id: [tag.id]

      get '/api/v1/items',
        params: { happened_after: (Time.now - 3.day), happened_before: (Time.now + 1.day) },
        headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body

      expect(json['resources'].size).to eq 1
      expect(json['summary']['expenses']).to eq 100
      expect(json['summary']['incomes']).to eq 0
      expect(json['summary']['balance']).to eq 100
    end

    it "无账目时 summary 全为 0" do
      user = User.create email: '1@163.com'

      get '/api/v1/items', headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body

      expect(json['summary']).to eq('expenses' => 0, 'incomes' => 0, 'balance' => 0)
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
      expect(json['errors']['amount'][0]).to eq "不能为空"
      expect(json['errors']['tags_id'][0]).to eq "不能为空"
      expect(json['errors']['happened_at'][0]).to eq "不能为空"
    end
  end

  describe "统计账目数据" do
    it "无匹配账目时返回空分组和零总额" do
      user = User.create! email: 'summary@example.com'
      get '/api/v1/items/summary',
        headers: user.generate_auth_header,
        params: { kind: 'expenses', group_by: 'happened_at' }

      expect(response).to have_http_status :ok
      expect(JSON.parse(response.body)).to eq('groups' => [], 'summary' => 0 )
    end

    it "按天分组，筛选排序" do
      user = User.create email: '1@163.com'
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      happened_at_1 = Time.now - 6.day
      happened_at_2 = Time.now - 1.day
      happened_at_3 = Time.now - 3.day
      Item.create! kind: "incomes", amount: 9100, happened_at: happened_at_1,
        user_id: user.id, tags_id: [tag.id]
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
      expect(json['groups'].size).to eq 3
      # groups.sort! 按照 happened_at 升序排序
      expect(json['groups'][0]['happened_at']).to eq happened_at_1&.in_time_zone("Asia/Shanghai")&.strftime("%F")
      expect(json['groups'][0]['amount']).to eq 300
      expect(json['groups'][1]['happened_at']).to eq happened_at_3&.in_time_zone("Asia/Shanghai")&.strftime("%F")
      expect(json['groups'][1]['amount']).to eq 300
      expect(json['groups'][2]['happened_at']).to eq happened_at_2&.in_time_zone("Asia/Shanghai")&.strftime("%F")
      expect(json['groups'][2]['amount']).to eq 300
      expect(json['summary']).to eq 900
    end

    it "按标签ID分组，筛选排序" do
      user = User.create email: '1@163.com'
      tag1 = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      tag2 = Tag.create! name: 'tag2', sign: '🍊', user_id: user.id
      tag3 = Tag.create! name: 'tag3', sign: '🍌', user_id: user.id
      Item.create! kind: "incomes", amount: 9100, happened_at: Time.now&.strftime("%F"),
        user_id: user.id, tags_id: [tag1.id, tag2.id]
      Item.create! kind: "expenses", amount: 100, happened_at: Time.now&.strftime("%F"),
        user_id: user.id, tags_id: [tag1.id, tag2.id]
      Item.create! kind: "expenses", amount: 200, happened_at: Time.now&.strftime("%F"),
        user_id: user.id, tags_id: [tag2.id, tag3.id]
      Item.create! kind: "expenses", amount: 300, happened_at: Time.now&.strftime("%F"),
        user_id: user.id, tags_id: [tag3.id, tag1.id]
      # summary amount tag1 400, tag2 300, tag3 500
      # order by amount desc: tag3, tag1, tag2
      get '/api/v1/items/summary',
        headers: user.generate_auth_header,
        params: {
          kind: 'expenses',
          group_by: 'tag_id',
          happened_after: Time.now - 1.day,
          happened_before: Time.now + 1.day
        }
        expect(response).to have_http_status :ok
        json = JSON.parse response.body
        expect(json['groups'].size).to eq 3
        expect(json['groups'][0]['tag_id']).to eq tag3.id
        expect(json['groups'][0]['amount']).to eq 500
        expect(json['groups'][1]['tag_id']).to eq tag1.id
        expect(json['groups'][1]['amount']).to eq 400
        expect(json['groups'][2]['tag_id']).to eq tag2.id
        expect(json['groups'][2]['amount']).to eq 300
        expect(json['summary']).to eq 600
    end
  end

  # TODO: 添加更多测试用例
end
