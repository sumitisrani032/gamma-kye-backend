class EmployeeLifecycleEvent < ApplicationRecord
  include BelongsToTenant

  EVENT_TYPES = %w[joining confirmation promotion transfer designation_change grade_change
                   department_change manager_change separation probation_extension].freeze

  belongs_to :employee
  belongs_to :performed_by, class_name: "User", optional: true
  belongs_to :workflow_instance, optional: true

  validates :event_type, presence: true, inclusion: { in: EVENT_TYPES }
  validates :event_date, presence: true
  validates :effective_date, presence: true

  scope :recent, -> { order(event_date: :desc) }
  scope :by_type, ->(type) { where(event_type: type) }
end
