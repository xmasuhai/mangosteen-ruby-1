require 'rails_helper'
require 'rspec_api_documentation/dsl'

resource "标签" do
  get "/api/v1/tags" do
    # 基础验证
    authentication :basic, :auth
    parameter :page, "页码"
    with_options scope: :resources do
      response_field :id, "ID"
      response_field :name, "标签名称"
      response_field :sign, "标签符号"
      response_field :user_id, "用户 ID"
      response_field :deleted_at, "删除时间"
    end

    let(:current_user) { User.create email: '1@163.com' }
    let(:auth) { "Bearer #{current_user.generate_jwt}" }

    example "获取标签" do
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
    # 基础验证
    authentication :basic, :auth
    parameter :name, "标签名称"
    parameter :sign, "标签符号"
    with_options scope: :resource do
      response_field :user_id, "用户 ID"
    end

    let(:current_user) { User.create email: '1@163.com' }
    let(:auth) { "Bearer #{current_user.generate_jwt}" }
    let(:name) { 'tag1' }
    let(:sign) { '😄' }

    example "创建标签" do
      do_request
      expect(status).to eq Rack::Utils.status_code(:ok)
      json = JSON.parse response_body
      expect(json["resource"]["id"]).to be_an(Numeric)
      expect(json["resource"]["name"]).to eq name
      expect(json["resource"]["sign"]).to eq sign
    end
  end
end
