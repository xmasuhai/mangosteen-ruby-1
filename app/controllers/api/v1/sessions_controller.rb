require "jwt"

class Api::V1::SessionsController < ApplicationController
  # 创建会话
  # @return [Object]
  def create
    session = Session.new params.permit :email, :code
    if session.valid?
      user = User.find_or_create_by email: session.email
      put("_______________________")
      put session
      put user
      put "params[:email]"
      put params[:email]
      put "params[:code]"
      put params[:code]
      put("_______________________")
      render status: :ok, json: { jwt: user.generate_jwt, message: "fuck" }
    else
      render status: :unprocessable_content, json: { errors: session.errors }
    end
  end
end
