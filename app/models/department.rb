class Department < ApplicationRecord
  include BelongsToTenant
  include Auditable

  belongs_to :company
  belongs_to :parent_department, class_name: "Department", optional: true
  belongs_to :head_employee, class_name: "Employee", optional: true

  has_many :sub_departments, class_name: "Department", foreign_key: :parent_department_id, dependent: :restrict_with_error
  has_many :employees, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 255 },
            uniqueness: { scope: [ :tenant_id, :company_id ] }
  validates :status, presence: true, inclusion: { in: %w[active inactive] }

  scope :active, -> { where(status: "active") }
  scope :root_departments, -> { where(parent_department_id: nil) }

  def ancestors
    chain = []
    current = parent_department
    while current
      chain << current
      current = current.parent_department
    end
    chain.reverse
  end
end
