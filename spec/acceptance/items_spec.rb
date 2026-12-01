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
    parameter :created_after, "创建起始时间（筛选条件）"
    parameter :created_before, "创建结束时间（筛选条件）"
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

    # 传参声明示例
    let(:created_after) { Time.now - 10.day }
    let(:created_before) { Time.now + 10.day }

    example "获取账目列表" do
      tag = Tag.create! name: 'tag', sign: '😄', user_id: current_user.id
      11.times do |i|
        Item.create! kind: i % 2 == 0 ? "expenses" : "incomes", amount: 100,
          user_id: current_user.id, tags_id: [tag.id],
          happened_at: Time.now # , created_at: Time.now
      end
      do_request
      expect(status).to eq 200
      json = JSON.parse response_body
      expect(json["resources"].size).to eq 10
      expect(json['pager']['count']).to eq 11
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

  # TODO: 其他接口的测试
end
