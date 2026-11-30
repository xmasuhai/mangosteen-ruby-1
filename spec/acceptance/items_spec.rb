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
    # 响应描述
    # response_field :id, "ID", scope: :resource
    # response_field :amount, "金额（单位：分）", scope: :resource
    # 共有选项语法 with_options
    with_options scope: :resources do
      response_field :id, "ID"
      response_field :amount, "金额（单位：分）"
    end

    # 传参声明示例
    let(:created_after) { "2026-11-10" }
    let(:created_before) { "2026-12-11" }

    example "获取账目" do
      11.times do
        Item.create amount: 100, created_at: "2026-11-20", user_id: current_user.id
      end
      do_request
      expect(status).to eq 200
      json = JSON.parse response_body
      expect(json["resources"].size).to eq 10
      expect(json['pager']['count']).to eq 11
    end
  end

  post "/api/v1/items" do
    let(:tag) { Tag.create name: 'tag1', sign: '😄', user_id: current_user.id }
    let(:id) { tag.id }
    parameter :amount, "金额（单位：分）", required: true
    parameter :note, "备注"
    parameter :tags_id, "标签 ID 数组", required: true
    parameter :happened_at, "发生时间", required: true
    with_options scope: :resource do
      response_field :id, "ID"
      response_field :amount, "金额（单位：分）"
      response_field :note, "备注"
      response_field :tags_id, "标签 ID 数组"
      response_field :user_id, "用户 ID"
      response_field :happened_at, "发生时间"
      response_field :deleted_at, "删除时间"
    end

    let(:amount) { 100 }
    let(:note) { '一条备注' }
    let(:tags_id) { [id] }
    let(:happened_at) { Time.now }

    example "创建账目" do
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      p("创建账目_______________________")
      p "json"
      p json
      p "tags_id"
      p tags_id
      p("_______________________创建账目")
      expect(json["resource"]["id"]).to be_an(Numeric)
      expect(json["resource"]["user_id"]).to eq current_user.id
      expect(json["resource"]["amount"]).to eq amount
      expect(json["resource"]["note"]).to eq note
      expect(json["resource"]["tags_id"]).to eq tags_id
    end
  end
end
