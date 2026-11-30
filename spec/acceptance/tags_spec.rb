require 'rails_helper'
require 'rspec_api_documentation/dsl'

resource "标签" do
  # 基础验证参数
  authentication :basic, :auth
  let(:current_user) { User.create email: '1@163.com' }
  let(:auth) { "Bearer #{current_user.generate_jwt}" }

  get "/api/v1/tags/:id" do
    let(:tag) { Tag.create name: 'tag1', sign: '😄', user_id: current_user.id }
    let(:id) { tag.id }
    with_options scope: :resource do
      response_field :id, "ID"
      response_field :name, "标签名称"
      response_field :sign, "标签符号"
      response_field :user_id, "用户 ID"
      response_field :deleted_at, "删除时间"
    end
    example "获取单个标签" do
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["resource"]["id"]).to eq tag.id
      expect(json["resource"]["user_id"]).to eq tag.user_id
    end
  end

  get "/api/v1/tags" do
    parameter :page, "页码"
    with_options scope: :resources do
      response_field :id, "ID"
      response_field :name, "标签名称"
      response_field :sign, "标签符号"
      response_field :user_id, "用户 ID"
      response_field :deleted_at, "删除时间"
    end

    example "获取标签列表" do
      11.times do |i|
        Tag.create name: "tag#{i}", sign: '😄',
          user_id: current_user.id
      end
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["resources"].size).to eq 10
      expect(json["pager"]["count"]).to eq 11
    end
  end

  post "/api/v1/tags" do
    parameter :name, "标签名称", required: true
    parameter :sign, "标签符号", required: true
    with_options scope: :resource do
      response_field :id, "ID"
      response_field :name, "标签名称"
      response_field :sign, "标签符号"
      response_field :user_id, "用户 ID"
      response_field :deleted_at, "删除时间"
    end

    let(:name) { 'tag1' }
    let(:sign) { '😄' }

    example "创建标签" do
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["resource"]["id"]).to be_an(Numeric)
      expect(json["resource"]["user_id"]).to eq current_user.id
      expect(json["resource"]["name"]).to eq name
      expect(json["resource"]["sign"]).to eq sign
    end
  end

  patch "/api/v1/tags/:id" do
    let(:tag) { Tag.create name: 'tag1', sign: '😄', user_id: current_user.id }
    let(:id) { tag.id }

    parameter :name, "修改名称"
    parameter :sign, "修改符号"
    with_options scope: :resource do
      response_field :id, "ID"
      response_field :name, "修改名称"
      response_field :sign, "修改符号"
      response_field :user_id, "用户 ID"
      response_field :deleted_at, "删除时间"
    end

    let(:name) { 'tag2' }
    let(:sign) { '🐶' }

    example "修改标签" do
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["resource"]["id"]).to be_an(Numeric)
      expect(json["resource"]["name"]).to eq name
      expect(json["resource"]["sign"]).to eq sign
    end
  end

  delete "/api/v1/tags/:id" do
    let(:tag) { Tag.create name: 'tag1', sign: '😄', user_id: current_user.id }
    let(:id) { tag.id }

    example "删除标签" do
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
    end
  end

  # 添加更多测试用例
end
