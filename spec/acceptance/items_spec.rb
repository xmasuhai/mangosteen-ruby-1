require 'rails_helper'
require 'rspec_api_documentation/dsl'
require_relative '../support/rspec_api_documentation'

resource "账目" do
  # 基础验证
  authentication :basic, :auth
  let(:current_user) { User.create email: '1@163.com' }
  let(:auth) { "Bearer #{current_user.generate_jwt}" }

  get "/api/v1/items" do
    # 添加输入
    parameter :page, "页码"
    parameter :happened_after, "创建起始时间（筛选条件）"
    parameter :happened_before, "创建结束时间（筛选条件）"
    # 响应描述 # 共有选项语法 with_options
    with_options scope: :resources do
      response_field :id, "ID"
      response_field :amount, "金额（单位：分）"
      response_field :kind, "类型（expenses: 支出，incomes: 收入）"
      response_field :happened_at, "发生时间"
      response_field :tags_id, "标签列表（ID 数组）"
      # response_field :user_id, "用户 ID"
      # response_field :deleted_at, "删除时间"
      response_field :note, "备注"
    end

    with_options scope: :summary do
      response_field :expenses, "支出总额（单位：分）"
      response_field :incomes, "收入总额（单位：分）"
      response_field :balance, "收支差额（支出 - 收入，单位：分）"
    end

    # 传参声明示例
    let(:happened_after) { Time.now - 10.day }
    let(:happened_before) { Time.now + 10.day }

    example "获取账目列表" do
      tag = Tag.create! name: 'tag', sign: '😄', user_id: current_user.id
      11.times do |i|
        Item.create! kind: i % 2 == 0 ? "expenses" : "incomes", amount: 100,
          user_id: current_user.id, tags_id: [tag.id],
          happened_at: Time.now
      end
      do_request
      expect(status).to eq 200
      json = JSON.parse response_body
      expect(json["resources"].size).to eq 10
      expect(json['pager']['count']).to eq 11
    end

    example "获取账目列表—返回收支汇总" do
      tag = Tag.create! name: 'tag', sign: '😄', user_id: current_user.id
      Item.create! kind: "expenses", amount: 100, user_id: current_user.id,
        tags_id: [tag.id], happened_at: Time.now
      Item.create! kind: "incomes", amount: 400, user_id: current_user.id,
        tags_id: [tag.id], happened_at: Time.now

      do_request
      expect(status).to eq 200
      json = JSON.parse response_body
      expect(json["resources"].size).to eq 2
      expect(json["summary"]["expenses"]).to eq 100
      expect(json["summary"]["incomes"]).to eq 400
      expect(json["summary"]["balance"]).to eq(-300)
    end
  end

  post "/api/v1/items" do
    parameter :amount, "金额（单位：分）", required: true
    parameter :kind, "类型（expenses: 支出，incomes: 收入）", required: true, enum: ["expenses", "incomes"]
    parameter :happened_at, "发生时间", required: true
    parameter :tags_id, "标签列表（ID 数组）", required: true
    parameter :note, "备注"
    with_options scope: :resource do
      response_field :id, "ID"
      response_field :amount, "金额（单位：分）"
      response_field :kind, "类型（expenses: 支出，incomes: 收入）"
      response_field :happened_at, "发生时间"
      response_field :tags_id, "标签列表（ID 数组）"
      # response_field :user_id, "用户 ID"
      # response_field :deleted_at, "删除时间"
      response_field :note, "备注"
    end

    let(:amount) { 9100 }
    let(:kind) { "expenses" }
    let(:tags) { (0..1).map{|i| Tag.create! name: "tag#{i}", sign: '😄', user_id: current_user.id } }
    let(:tags_id) { tags.map(&:id) }
    let(:happened_at) { Time.now || "2027-01-01T00:00:00+08:00" }
    let(:note) { '一条备注' }

    example "创建账目" do
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["resource"]["id"]).to be_an(Numeric)
      expect(json["resource"]["user_id"]).to eq current_user.id
      expect(json["resource"]["amount"]).to eq amount
      expect(json["resource"]["tags_id"]).to eq tags_id
      expect(json["resource"]["note"]).to eq note
    end
  end

  get "/api/v1/items/summary" do
    parameter :happened_after, "起始时间（筛选条件）", required: true
    parameter :happened_before, "结束时间（筛选条件）", required: true
    parameter :kind, "账目类型（可选值：expenses, incomes）", required: true, enum: ["expenses", "incomes"]
    parameter :group_by, "分组依据（可选值：tag_id, happened_at", required: true, enum: ["tag_id", "happened_at"]
    response_field :groups, "分组信息列表"
    response_field :summary, "总金额（单位：分）"
    let(:happened_after) { (Time.now - 10.day)&.strftime("%F") }
    let(:happened_before) { (Time.now + 10.day)&.strftime("%F") }
    let(:kind) { "expenses" }

    # let(:group_by) { "happened_at" }
    example "统计信息（按 happened_at 分组）" do
      user = current_user
      tag = Tag.create! name: 'tag1', sign: '🍎', user_id: user.id
      happened_at_1 = Time.now - 6.day
      happened_at_2 = Time.now - 1.day
      happened_at_3 = Time.now - 3.day
      Item.create! kind: "incomes", amount: 9100, happened_at: happened_at_1&.strftime("%F"),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 100, happened_at: happened_at_1&.strftime("%F"),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 200, happened_at: happened_at_1&.strftime("%F"),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 100, happened_at: happened_at_2&.strftime("%F"),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 200, happened_at: happened_at_2&.strftime("%F"),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 100, happened_at: happened_at_3&.strftime("%F"),
        user_id: user.id, tags_id: [tag.id]
      Item.create! kind: "expenses", amount: 200, happened_at: happened_at_3&.strftime("%F"),
        user_id: user.id, tags_id: [tag.id]
      do_request group_by: "happened_at"
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["groups"].size).to eq 3
      expect(json["groups"][0]["happened_at"]).to eq happened_at_1&.strftime("%F")
      expect(json["groups"][0]["amount"]).to eq 300
      expect(json["groups"][1]["happened_at"]).to eq happened_at_3&.strftime("%F")
      expect(json["groups"][1]["amount"]).to eq 300
      expect(json["groups"][2]["happened_at"]).to eq happened_at_2&.strftime("%F")
      expect(json["groups"][2]["amount"]).to eq 300
      expect(json["summary"]).to eq 900
    end

    # let(:group_by) { "tag_id" }
    example "统计信息（按 tag_id 分组）" do
      user = current_user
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
      do_request group_by: "tag_id"
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["groups"].size).to eq 3
      expect(json['groups'][0]['tag_id']).to eq tag3.id
      expect(json['groups'][0]['amount']).to eq 500
      expect(json['groups'][1]['tag_id']).to eq tag1.id
      expect(json['groups'][1]['amount']).to eq 400
      expect(json['groups'][2]['tag_id']).to eq tag2.id
      expect(json['groups'][2]['amount']).to eq 300
      expect(json["summary"]).to eq 600
    end
  end

  # TODO: 其他接口的测试
end
