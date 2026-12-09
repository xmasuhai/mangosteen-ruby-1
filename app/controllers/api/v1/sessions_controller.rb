require "jwt"

class Api::V1::SessionsController < ApplicationController
  # 创建会话
  # @return [String] jwt
  # @return [String] errors
  # @return [Integer] status
  def create
    session = Session.new params.permit :email, :code
    if session.valid?
      user = User.find_or_create_by email: session.email
      render status: :ok, json: { jwt: user.generate_jwt }
    else
      render status: :unprocessable_content, json: { errors: session.errors }
    end
    # 如果是测试环境，则跳过验证码查找
    # if Rails.env.test?
    #   return render status: :unauthorized, json: { errors: "邮箱或验证码错误" } unless
    #     params[:code] == "123456"
    # else
    #   canSignIn = ValidationCode.exists? email: params[:email], code: params[:code], used_at: nil
    #   return render status: :unauthorized, json: { errors: "邮箱或验证码错误" } unless canSignIn
    # end
    # user = User.find_or_create_by email: params[:email]
    # render status: :ok, json: { jwt: user.generate_jwt }
  end
end
