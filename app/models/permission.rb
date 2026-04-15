class Permission < ApplicationRecord
  SCOPES = %w[global department team self].freeze

  has_many :role_permissions, dependent: :destroy
  has_many :roles, through: :role_permissions

  validates :resource, presence: true, length: { maximum: 100 }
  validates :action, presence: true, length: { maximum: 50 }
  validates :scope, presence: true, inclusion: { in: SCOPES }
  validates :resource, uniqueness: { scope: [ :action, :scope ] }

  def key
    "#{resource}:#{action}:#{scope}"
  end
end
