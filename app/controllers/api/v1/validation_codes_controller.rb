class Api::V1::ValidationCodesController < ApplicationController
  # 发送验证码.
  # @return [Object]
  def create
    # 查找60秒内创建的 ValidationCode
    return render status: :too_many_requests, json: { reason: "too_many_requests" } if
      ValidationCode.exists?(email: params[:email], kind: "sign_in", created_at: 1.minutes.ago..Time.now)
    validation_code = ValidationCode.new email: params[:email], kind: "sign_in"
    if validation_code.save
      render status: :ok
    else
      render json: { errors: validation_code.errors }, status: :unprocessable_content
    end
  end
end
