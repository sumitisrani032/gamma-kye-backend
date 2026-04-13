class Tenant < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :roles, dependent: :destroy
  has_many :user_roles, dependent: :destroy

  enum :status, { active: "active", suspended: "suspended", trial: "trial" }
  enum :plan, { starter: "starter", professional: "professional", enterprise: "enterprise" }

  validates :name, presence: true, length: { maximum: 255 }
  validates :subdomain, presence: true, uniqueness: true, length: { maximum: 100 },
            format: { with: /\A[a-z0-9]([a-z0-9\-]*[a-z0-9])?\z/, message: "must be lowercase alphanumeric and hyphens only" }
  validates :domain, uniqueness: true, allow_nil: true, length: { maximum: 255 }
  validates :status, presence: true
  validates :plan, presence: true

  def active_or_trial?
    active? || trial?
  end
end
