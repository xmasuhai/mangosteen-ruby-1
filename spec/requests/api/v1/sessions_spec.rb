require 'rails_helper'

RSpec.describe "Api::V1::Sessions", type: :request do
  describe "登录会话" do
    it "可以登录（创建会话）" do
      user = User.create email: '1@163.com'
      validation_code = ValidationCode.create email: user.email, kind: "sign_in"
      post '/api/v1/session', params: { email: user.email, code: validation_code.code }
      expect(response).to have_http_status(:ok)
      json = JSON.parse response.body
      expect(json["jwt"]).to be_a(String)
    end
    it "首次注册，可以成功登录，邮箱、验证码正确" do
      validation_code = ValidationCode.create email: '1@163.com', kind: "sign_up"
      post '/api/v1/session', params: { email: validation_code.email , code: validation_code.code }
      expect(response).to have_http_status(:ok)
      json = JSON.parse response.body
      expect(json["jwt"]).to be_a String
    end
    it "登录邮箱地址格式不正确。验证码为空" do
      post '/api/v1/session', params: { email: "1@", code: '' }
      expect(response).to have_http_status(:unprocessable_content)
      json = JSON.parse response.body
      expect(json["errors"]["email"][0]).to eq("格式不正确")
      expect(json["errors"]["code"][0]).to eq("不能为空")
    end
    it "登录邮箱地址错误。有验证码" do
      validation_code = ValidationCode.create email: '1@163.com', kind: "sign_up"
      post '/api/v1/session', params: { email: '2@163.com', code: validation_code.code }
      expect(response).to have_http_status(:unprocessable_content)
      json = JSON.parse response.body
      expect(json["errors"]["code"][0]).to eq "未找到对应的记录"
    end
    it "登录邮箱地址有记录。验证码错误" do
      validation_code = ValidationCode.create email: '1@163.com', kind: "sign_up"
      post '/api/v1/session', params: { email: validation_code.email, code: 'xxxx' }
      expect(response).to have_http_status(:unprocessable_content)
      json = JSON.parse response.body
      expect(json["errors"]["code"][0]).to eq "未找到对应的记录"
    end
    it "正确的邮箱但错误的验证码不能登录" do
      validation_code = ValidationCode.create email: '1@163.com', kind: "sign_in"
      post '/api/v1/session', params: { email: validation_code.email, code: '123456' }
      expect(response).to have_http_status(:unprocessable_content)
      json = JSON.parse response.body
      expect(json["errors"]["code"][0]).to eq "未找到对应的记录"
    end
    it "验证码使用后不能重复使用" do
      validation_code = ValidationCode.create email: '1@163.com', kind: "sign_in"
      expect(validation_code.reload.used_at).to be_nil
      # First login should succeed
      post '/api/v1/session', params: { email: validation_code.email, code: validation_code.code }
      expect(response).to have_http_status(:ok)
      expect(validation_code.reload.used_at).not_to be_nil
      # Second login with same code should fail
      post '/api/v1/session', params: { email: validation_code.email, code: validation_code.code }
      expect(response).to have_http_status(:unprocessable_content)
      json = JSON.parse response.body
      expect(json["errors"]["code"][0]).to eq "未找到对应的记录"
    end
  end
end
