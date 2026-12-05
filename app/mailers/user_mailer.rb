class UserMailer < ApplicationMailer
  # 自定义发送邮件.
  #
  # @param [Object] email Param documentation.
  # @return [Object]
  def welcome_email(email)
    validation_code = ValidationCode.order(created_at: :desc).find_by_email(email)
    @code = validation_code.code
    mail(to: validation_code.email, subject: "山竹记账验证码")
  end
end
