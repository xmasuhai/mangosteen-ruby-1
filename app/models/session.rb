class Session
  include ActiveModel::Model
  attr_accessor :email, :code
  validates :email, :code, presence: true
  validates :email, format: { with: /\A[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{1,6}\z/ }

  validate :check_validation_code

  # 检查验证码.
  # @return [Object]
  def check_validation_code
    return self.errors.add :code, :not_found if self.code.empty?
    validation_code = ValidationCode.find_by(email: self.email, code: self.code, used_at: nil)
    if validation_code
      validation_code.update!(used_at: Time.current)
    else
      self.errors.add :code, :not_found
      self.errors.add :email, :not_found
    end
  end
end
