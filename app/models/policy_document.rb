class PolicyDocument < ApplicationRecord
  include BelongsToTenant
  include Auditable

  CATEGORIES = %w[hr_policy code_of_conduct compliance safety travel benefits other].freeze
  STATUSES = %w[draft published archived].freeze
  APPLICABLE_SCOPES = %w[all department location grade].freeze

  belongs_to :attachment
  belongs_to :published_by, class_name: "User", optional: true
  belongs_to :previous_version, class_name: "PolicyDocument", optional: true

  has_many :acknowledgements, class_name: "PolicyAcknowledgement", dependent: :destroy

  validates :title, presence: true, length: { maximum: 255 }
  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :applicable_to, inclusion: { in: APPLICABLE_SCOPES }
  validates :version_number, numericality: { greater_than: 0 }

  scope :published, -> { where(status: "published") }
  scope :active, -> { published.where("expiry_date IS NULL OR expiry_date >= ?", Date.current) }
  scope :requiring_acknowledgement, -> { where(acknowledgement_required: true) }
  scope :by_category, ->(cat) { where(category: cat) }

  def published?
    status == "published"
  end

  def applicable_to_employee?(employee)
    return true if applicable_to == "all"
    case applicable_to
    when "department" then applicable_ids.include?(employee.department_id)
    when "location" then applicable_ids.include?(employee.location_id)
    when "grade" then applicable_ids.include?(employee.grade_id)
    else false
    end
  end

  def acknowledgement_stats
    total = acknowledgements.count
    acknowledged = acknowledgements.where(status: "acknowledged").count
    { total: total, acknowledged: acknowledged, pending: total - acknowledged }
  end
end
