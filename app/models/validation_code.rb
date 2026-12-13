class ValidationCode < ApplicationRecord
  # email必填
  validates :email, presence: true
  # email合法格式验证
  # format: { with: /\A.+@.+\z/, }
  # /\A[^@\s]+@[^@\s]+\z/
  # /\A[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{1,6}\z/
  validates :email, format: {
    # with: /\A[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{1,6}\z/, message: :invalid
    with: /\A[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{1,6}\z/
  }

  # 钩子函数
  before_create :generate_code
  # 保存成功后执行
  after_create :send_email

  enum :kind, { sign_in: 0, sign_up: 1, reset_password: 2 }

  # 生成验证码.
  # @return [Object]
  def generate_code
    self.code = SecureRandom.random_number.to_s[2..7]
  end

  # 发送邮件.
  # 仅生产环境才发送邮件，开发测试环境直接返回
  # @return [Object]
  def send_email
    UserMailer.welcome_email(self.email).deliver_now
    # if Rails.env.production?
    #   UserMailer.welcome_email(self.email).deliver # old version
    # else
    #   UserMailer.welcome_email(self.email)
    # end
  end
end
