class Session
  include ActiveModel::Model
  attr_accessor :email, :code
  validates :email, :code, presence: true
  validates :email, format: { with: /\A[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{1,6}\z/ }

  validate :check_validation_code

  # 检查验证码.
  # @return [Object]
  def check_validation_code
    return if Rails.env.test? and self.code == "123456"
    return if self.code.empty?
    self.errors.add :email, :not_found unless
      ValidationCode.exists? email: self.email, code: self.code, used_at: nil
  end
end
