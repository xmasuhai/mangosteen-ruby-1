class ValidationCode < ApplicationRecord
  # email必填
  validates :email, presence: true
  # 钩子函数
  before_create :generate_code
  # 保存成功后执行
  after_create :send_email

  enum :kind, { sign_in: 0, reset_password: 1 }

  # 生成验证码.
  # @return [Object]
  def generate_code
    self.code = SecureRandom.random_number.to_s[2..7]
  end

  # 发送邮件.
  #
  # @return [Object]
  def send_email
    UserMailer.welcome_email(self.email).deliver_now
  end
end
