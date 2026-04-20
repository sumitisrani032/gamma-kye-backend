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

  # Semantic tiers — exposed to the frontend via /manage/roles/rank_guide
  # so HR sees meaningful labels when picking a rank for a custom role.
  # Order matters: most senior first.
  RANK_TIERS = [
    {
      rank: 100,
      label: "Organization Head",
      examples: [ "Tenant Admin", "CEO", "Founder" ],
      description: "Full authority. Never needs approval from anyone."
    },
    {
      rank: 80,
      label: "Director / C-Level",
      examples: [ "HR Director", "CTO", "CFO", "VP Engineering" ],
      description: "Senior leadership. Outranks managers. Only steps above 80 require approval."
    },
    {
      rank: 60,
      label: "Senior Manager",
      examples: [ "HR Manager", "Head of Department", "Senior Manager" ],
      description: "Manages other managers. Typical approver for leave/WFH at the final step."
    },
    {
      rank: 40,
      label: "Manager / Team Lead",
      examples: [ "Department Manager", "Team Lead", "Engineering Manager" ],
      description: "Manages a team directly. Typically first-line approver."
    },
    {
      rank: 20,
      label: "Individual Contributor",
      examples: [ "Employee", "Engineer", "Analyst", "Designer" ],
      description: "Standard employee. All approval steps apply."
    },
    {
      rank: 0,
      label: "No Seniority (Default)",
      examples: [],
      description: "Default for custom roles. Treated as lowest — every approval step applies. Pick a higher tier if this role should outrank anyone."
    }
  ].freeze

  # Suggest the nearest tier for a given rank (used when displaying a role).
  def tier_label
    tier = RANK_TIERS.find { |t| rank >= t[:rank] } || RANK_TIERS.last
    tier[:label]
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
