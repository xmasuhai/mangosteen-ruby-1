require 'rails_helper'

RSpec.describe "Api::V1::ValidationCodes", type: :request do
  describe "验证码" do
    it "可以被发送" do
      post '/api/v1/validation_codes', params: { email: '1@163.com' }
      expect(response).to have_http_status(:ok)
    end

    it "发送太频繁就会返回429" do
      post '/api/v1/validation_codes', params: { email: '1@163.com' }
      expect(response).to have_http_status(:ok)
      post '/api/v1/validation_codes', params: { email: '1@163.com' }
      expect(response).to have_http_status(:too_many_requests)
    end

    it "邮箱地址不合法就返回 422" do
      post '/api/v1/validation_codes', params: { email: '1@' }
      expect(response).to have_http_status(:unprocessable_content)
      json = JSON.parse(response.body)
      # 邮箱地址不合法
      expect(json['errors']['email'][0]).to eq('is invalid')
    end
  end
end
