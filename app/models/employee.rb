class Employee < ApplicationRecord
  include BelongsToTenant
  include Auditable

  EMPLOYMENT_TYPES = %w[full_time part_time contract intern].freeze
  EMPLOYMENT_STATUSES = %w[active on_notice relieved absconding terminated retired].freeze
  GENDERS = %w[male female other undisclosed].freeze
  ONBOARDING_STATUSES = %w[invited password_set profile_incomplete active].freeze
  WORK_MODES = %w[office wfh hybrid].freeze

  belongs_to :user
  belongs_to :company
  belongs_to :department
  belongs_to :designation
  belongs_to :grade, optional: true
  belongs_to :location
  belongs_to :business_unit, optional: true
  belongs_to :reporting_manager, class_name: "Employee", optional: true

  has_many :direct_reports, class_name: "Employee", foreign_key: :reporting_manager_id, dependent: :nullify
  has_one :personal_detail, class_name: "EmployeePersonalDetail", dependent: :destroy
  has_many :bank_details, class_name: "EmployeeBankDetail", dependent: :destroy
  has_many :documents, class_name: "EmployeeDocument", dependent: :destroy
  has_many :lifecycle_events, class_name: "EmployeeLifecycleEvent", dependent: :destroy
  has_many :custom_field_values, class_name: "EmployeeCustomFieldValue", dependent: :destroy
  has_many :leave_balances, dependent: :destroy
  has_many :leave_requests, dependent: :destroy
  has_many :shift_assignments, dependent: :destroy
  has_many :attendance_records, dependent: :destroy
  has_many :attendance_regularizations, dependent: :destroy
  has_many :attendance_summaries, dependent: :destroy
  has_many :overtime_records, dependent: :destroy
  has_many :comp_off_credits, dependent: :destroy
  has_many :wfh_requests, dependent: :destroy

  validates :employee_number, presence: true, uniqueness: { scope: :tenant_id }
  validates :first_name, presence: true, length: { maximum: 100 }
  validates :last_name, presence: true, length: { maximum: 100 }
  validates :email_official, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :date_of_joining, presence: true
  validates :employment_type, presence: true, inclusion: { in: EMPLOYMENT_TYPES }
  validates :employment_status, presence: true, inclusion: { in: EMPLOYMENT_STATUSES }
  validates :gender, inclusion: { in: GENDERS }, allow_nil: true
  validates :onboarding_status, inclusion: { in: ONBOARDING_STATUSES }, allow_nil: true
  validates :work_mode, inclusion: { in: WORK_MODES }, allow_nil: true
  validate :reporting_manager_not_circular, if: :reporting_manager_id_changed?
  validate :reporting_manager_not_self, if: :reporting_manager_id_changed?

  scope :active, -> { where(employment_status: "active") }
  scope :in_department, ->(dept_id) { where(department_id: dept_id) }
  scope :reporting_to, ->(manager_id) { where(reporting_manager_id: manager_id) }

  def full_name
    [ first_name, middle_name, last_name ].compact_blank.join(" ")
  end

  def active_employee?
    employment_status == "active"
  end

  def onboarding_complete?
    onboarding_status == "active"
  end

  def permanent_wfh?
    work_mode == "wfh"
  end

  def wfh_eligible?
    work_mode.in?(%w[wfh hybrid])
  end

  def current_shift
    shift_assignments.where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)", Date.current, Date.current)
                     .order(effective_from: :desc)
                     .first&.shift
  end

  private

  def reporting_manager_not_self
    if reporting_manager_id == id
      errors.add(:reporting_manager_id, "cannot be yourself")
    end
  end

  def reporting_manager_not_circular
    return unless reporting_manager_id.present?

    visited = Set.new([ id ])
    current = reporting_manager_id

    while current.present?
      if visited.include?(current)
        errors.add(:reporting_manager_id, "creates a circular reporting chain")
        return
      end
      visited << current
      current = Employee.where(id: current).pick(:reporting_manager_id)
    end
  end
end
