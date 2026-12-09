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
  end
end
