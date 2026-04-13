class Role < ApplicationRecord
  include BelongsToTenant

  has_many :role_permissions, dependent: :destroy
  has_many :permissions, through: :role_permissions
  has_many :user_roles, dependent: :destroy
  has_many :users, through: :user_roles

  validates :name, presence: true, length: { maximum: 100 },
            uniqueness: { scope: :tenant_id }

  scope :system_roles, -> { where(is_system_role: true) }

  def system_role?
    is_system_role
  end
end
