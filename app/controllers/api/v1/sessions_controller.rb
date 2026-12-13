require "jwt"

class Api::V1::SessionsController < ApplicationController
  # 创建会话
  # @return [Object]
  def create
    session = Session.new params.permit :email, :code
    if session.valid?
      user = User.find_or_create_by email: session.email
      p("_______________________")
      p session
      p user
      p "params[:email]"
      p params[:email]
      p "params[:code]"
      p params[:code]
      p("_______________________")
      render status: :ok, json: { jwt: user.generate_jwt, message: "fuck" }
    else
      render status: :unprocessable_content, json: { errors: session.errors }
    end
  end
end
