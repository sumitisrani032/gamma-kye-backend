class User < ApplicationRecord
  include BelongsToTenant

  has_many :refresh_tokens, dependent: :destroy

  has_secure_password

  enum :role, { employee: "employee", hr_manager: "hr_manager", admin: "admin", super_admin: "super_admin" }
  enum :status, { active: "active", inactive: "inactive", locked: "locked" }

  validates :email, presence: true, uniqueness: { scope: :tenant_id, case_sensitive: false },
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :first_name, presence: true, length: { maximum: 100 }
  validates :last_name, presence: true, length: { maximum: 100 }
  validates :role, presence: true
  validates :status, presence: true
  validates :password, length: { minimum: 8 }, if: -> { password.present? }

  before_save :downcase_email

  def full_name
    "#{first_name} #{last_name}"
  end

  def active_for_auth?
    active?
  end

  private

  def downcase_email
    self.email = email.downcase
  end
end
