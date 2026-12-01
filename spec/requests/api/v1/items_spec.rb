require 'rails_helper'

RSpec.describe "Api::V1::Items", type: :request do
  describe "账目获取（分页）" do
    it "分页验证（未登录）" do
      user1 = User.create email: '1@163.com'
      user2 = User.create email: '2@163.com'
      commonItemAttr = { amount: 199, happened_at: Time.now, tags_id: [1], kind: 'expenses' }
      item1 = { **commonItemAttr, user_id: user1.id }
      item2 = { **commonItemAttr, user_id: user2.id }
      11.times do Item.create item1 end
      5.times do Item.create item2 end
      get '/api/v1/items'
      expect(response).to have_http_status :unauthorized
    end
    it "分页验证（已登录）" do
      user1 = User.create email: '1@163.com'
      user2 = User.create email: '2@163.com'
      commonItemAttr = { amount: 199, happened_at: Time.now, tags_id: [1], kind: 'expenses' }
      item1 = { **commonItemAttr, user_id: user1.id }
      item2 = { **commonItemAttr, user_id: user2.id }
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
    it "按日期筛选" do
      user = User.create email: '1@163.com'
      commonItemAttr = { amount: 199, happened_at: "2026-01-01",
        tags_id: [1], kind: 'expenses', user_id: user.id }
      # item1 = Item.create amount: 100, created_at: Time.new(2026, 1, 2)
      itemObj1 = { **commonItemAttr, created_at: "2026-01-02" }
      itemObj2 = { **commonItemAttr, created_at: "2026-02-01" }
      itemObj3 = { **commonItemAttr, created_at: "2026-02-02" }
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2
      item3 = Item.create itemObj3

      get '/api/v1/items?created_after=2026-01-01&created_before=2026-02-01',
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
    it "按日期筛选（边界条件：时区）" do
      user = User.create email: '1@163.com'
      itemObj = { amount: 199, happened_at: "2026-01-01",
        tags_id: [1], kind: 'expenses', user_id: user.id, created_at: "2027-01-01" }
      # item = Item.create amount: 100, created_at: Time.new(2027, 1, 1, 0, 0, 0, "+00:00")
      # item = Item.create amount: 100, created_at: Time.new(2027, 1, 1, 0, 0, 0, "Z")
      item = Item.create itemObj

      get '/api/v1/items?created_after=2027-01-01&created_before=2027-01-02',
        headers: user.generate_auth_header

      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 1
      expect(json['resources'][0]['id']).to eq item.id
    end
    it "按日期筛选（边界条件：开始日期范围未传参完整）" do
      user = User.create email: '1@163.com'
      commonItemAttr = { amount: 199, happened_at: "2026-01-01",
        tags_id: [1], kind: 'expenses', user_id: user.id }
      itemObj1 = { **commonItemAttr, created_at: "2027-01-01"}
      itemObj2 = { **commonItemAttr, created_at: "2026-12-01"}
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2

      get '/api/v1/items?created_after=2027-01-01', headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 2
      expect(json['resources'][0]['id']).to eq item1.id
      expect(json['resources'][0]['id']).not_to eq item2.id
    end
    it "按日期筛选（边界条件：结束日期范围未传参完整）" do
      user = User.create email: '1@163.com'
      commonItemAttr = { amount: 199, happened_at: "2026-01-01",
        tags_id: [1], kind: 'expenses', user_id: user.id }
      itemObj1 = { **commonItemAttr, created_at: "2027-01-01"}
      itemObj2 = { **commonItemAttr, created_at: "2027-02-01"}
      item1 = Item.create itemObj1
      item2 = Item.create itemObj2

      get '/api/v1/items?created_before=2027-01-02', headers: user.generate_auth_header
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
        params: { amount: 99, tags_id: [tag1.id, tag2.id],
          happened_at: "2027-01-01T00:00:00+08:00", kind: 'expense' }
      expect(response).to have_http_status :forbidden
      json = JSON.parse response.body
      p("登录后创建其他用户标签的账目_______________________")
      p "json"
      p json
      p("_______________________登录后创建其他用户标签的账目")
      expect(json['errors'][0]).to eq "Tags 不属于当前用户"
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

  # TODO: 添加更多测试用例
end
