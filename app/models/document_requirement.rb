class DocumentRequirement < ApplicationRecord
  include BelongsToTenant
  include Auditable

  APPLICABLE_SCOPES = %w[all department location grade].freeze

  has_many :employee_documents, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :tenant_id }
  validates :document_type, presence: true, inclusion: { in: EmployeeDocument::DOCUMENT_TYPES }
  validates :applicable_to, inclusion: { in: APPLICABLE_SCOPES }

  scope :active, -> { where(is_active: true) }
  scope :mandatory, -> { where(is_mandatory: true) }

  def applicable_to_employee?(employee)
    return true if applicable_to == "all"
    case applicable_to
    when "department" then applicable_ids.include?(employee.department_id)
    when "location" then applicable_ids.include?(employee.location_id)
    when "grade" then applicable_ids.include?(employee.grade_id)
    else false
    end
  end
end
