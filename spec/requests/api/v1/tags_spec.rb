require 'rails_helper'

RSpec.describe "Api::V1::Tags", type: :request do
  describe "获取标签列表" do
    it "未登录获取标签列表" do
      get '/api/v1/tags'
      expect(response).to have_http_status :unauthorized
    end
    it "已登录获取标签列表（分页）" do
      user = User.create email: '1@163.com'
      user2 = User.create email: '2@163.com'
      11.times do |i|
        Tag.create name: "tag#{i}", user_id: user.id, sign: '😄'
        Tag.create name: "tag#{i}", user_id: user2.id, sign: '😃'
      end

      get '/api/v1/tags', headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 10
      expect(json['pager']['count']).to eq 11

      get '/api/v1/tags', headers: user.generate_auth_header, params: { page: 2 }
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resources'].size).to eq 1
      expect(json['pager']['count']).to eq 11
    end
  end

  describe "获取单个标签" do
    it "未登录获取标签" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'tag1', sign: '😄', user_id: user.id
      get "/api/v1/tags/#{tag.id}"
      expect(response).to have_http_status :unauthorized
    end
    it "已登录获取标签" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'tag1', sign: '😄', user_id: user.id
      get "/api/v1/tags/#{tag.id}", headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resource']['id']).to eq tag.id
      expect(json['resource']["name"]).to eq tag.name
      expect(json['resource']["sign"]).to eq tag.sign
    end
    it "已登录获取不属于自己的标签" do
      user = User.create email: '1@163.com'
      other_user = User.create email: '2@163.com'
      tag = Tag.create name: 'tag1', sign: '😄', user_id: other_user.id
      get "/api/v1/tags/#{tag.id}", headers: user.generate_auth_header
      expect(response).to have_http_status :forbidden
    end
  end

  describe "创建标签" do
    it "未登录创建标签" do
      post '/api/v1/tags', params: { name: 'tag1', sign: '😄' }
      expect(response).to have_http_status :unauthorized
    end
    it "已登录创建标签" do
      user = User.create email: '1@163.com'
      tag = { name: 'tag1', sign: '😄' }
      post '/api/v1/tags', headers: user.generate_auth_header,
        params: tag

      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resource']['id']).to be_an(Numeric)
      expect(json['resource']["name"]).to eq tag[:name]
      expect(json['resource']["sign"]).to eq tag[:sign]
    end
    it "登录后，创建标签失败，没填 name" do
      tag = { name: 'tag1', sign: '😄' }
      user = User.create email: '1@163.com'
      post '/api/v1/tags', headers: user.generate_auth_header,
        params: tag.except(:name)

      expect(response).to have_http_status :unprocessable_content # 422
      json = JSON.parse response.body
      expect(json['errors']["name"][0]).to eq "can't be blank"
    end
    it "登录后，创建标签失败，没填 sign" do
      tag = { name: 'tag1', sign: '😄' }
      user = User.create email: '1@163.com'
      post '/api/v1/tags', headers: user.generate_auth_header,
        params: tag.except(:sign)

      expect(response).to have_http_status :unprocessable_content # 422
      json = JSON.parse response.body
      expect(json['errors']["sign"][0]).to eq "can't be blank"
    end
  end

  describe "更新标签" do
    it "未登录修改标签" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'x', sign: '😄', user_id: user.id
      patch "/api/v1/tags/#{tag.id}", params: { name: 'y', sign: '🐱' }
      expect(response).to have_http_status :unauthorized
    end
    it "已登录修改标签" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'x', sign: '😄', user_id: user.id
      patch "/api/v1/tags/#{tag.id}", headers: user.generate_auth_header,
        params: { name: 'y', sign: '🐱' }

      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resource']['id']).to eq tag.id
      expect(json['resource']["name"]).to eq 'y'
      expect(json['resource']["sign"]).to eq '🐱'
    end
    it "已登录，禁止修改其他用户的标签" do
      user = User.create email: '1@163.com'
      another_user = User.create email: '2@163.com'
      # tag = Tag.create name: 'x', sign: '😄', user_id: user.id
      else_tag = Tag.create name: 'x', sign: '😮', user_id: another_user.id

      patch "/api/v1/tags/#{else_tag.id}",
        headers: user.generate_auth_header,
        params: { name: 'y', sign: '🐱' }
      expect(response).to have_http_status :forbidden
    end
    it "登录后，部分更新标签，没填 sign" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'x', sign: '😄', user_id: user.id
      patch "/api/v1/tags/#{tag.id}", headers: user.generate_auth_header,
        params: { name: 'y' }

      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resource']['id']).to eq tag.id
      expect(json['resource']["name"]).to eq 'y'
      expect(json['resource']["sign"]).to eq tag.sign
    end
    it "登录后，部分更新标签，没填 name" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'x', sign: '😄', user_id: user.id
      patch "/api/v1/tags/#{tag.id}", headers: user.generate_auth_header,
        params: { sign: '🐱' }

      expect(response).to have_http_status :ok
      json = JSON.parse response.body
      expect(json['resource']['id']).to eq tag.id
      expect(json['resource']["name"]).to eq tag.name
      expect(json['resource']["sign"]).to eq '🐱'
    end
  end

  describe "删除标签" do
    it "未登录删除标签" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'x', sign: '😄', user_id: user.id
      delete "/api/v1/tags/#{tag.id}"
      expect(response).to have_http_status :unauthorized
    end
    it "登录后删除标签" do
      user = User.create email: '1@163.com'
      tag = Tag.create name: 'x', sign: '😄', user_id: user.id
      delete "/api/v1/tags/#{tag.id}", headers: user.generate_auth_header
      expect(response).to have_http_status :ok
      # tag = Tag.find tag.id
      tag.reload
      # 临时判断，后续改为再次请求单个tag
      expect(tag.deleted_at).not_to eq nil
    end
    it "登录后删除别人的标签" do
      user = User.create email: '1@163.com'
      other = User.create email: '2@163.com'
      tag = Tag.create name: 'x', sign: '😄', user_id: other.id
      delete "/api/v1/tags/#{tag.id}", headers: user.generate_auth_header
      expect(response).to have_http_status :forbidden
      tag.reload
      expect(tag.deleted_at).to eq nil
    end
  end

  # 添加更多测试用例
end
