class Role < ApplicationRecord
  include BelongsToTenant

  # Rank is the "seniority" score used by WorkflowService to auto-skip
  # role-based approval steps when the initiator outranks the required approver.
  #
  # Conventions (system roles — see RbacSeedService::SYSTEM_ROLES):
  #   Tenant Admin       = 100  (max — can approve anything)
  #   HR Director        = 80
  #   HR Manager         = 60
  #   Department Manager = 40
  #   Employee           = 20   (baseline — always needs approval above)
  #
  # Custom roles default to rank 0 (no seniority — every approval step applies).
  # Tenants can set any rank 0..100; higher = more senior.
  MIN_RANK = 0
  MAX_RANK = 100

  # Semantic tier labels for a given rank are defined in config/role_rank_tiers.yml
  # and loaded via RoleRankTier. Edit that file (not this model) to adjust copy.
  def tier_label
    RoleRankTier.label_for(rank: rank)
  end

  has_many :role_permissions, dependent: :destroy
  has_many :permissions, through: :role_permissions
  has_many :user_roles, dependent: :destroy
  has_many :users, through: :user_roles

  validates :name, presence: true, length: { maximum: 100 },
            uniqueness: { scope: :tenant_id }
  validates :rank, numericality: {
    only_integer: true,
    greater_than_or_equal_to: MIN_RANK,
    less_than_or_equal_to: MAX_RANK
  }

  scope :system_roles, -> { where(is_system_role: true) }

  def system_role?
    is_system_role
  end
end
