class WorkflowStep < ApplicationRecord
  belongs_to :workflow_definition

  has_many :workflow_step_instances, dependent: :destroy

  APPROVER_TYPES = %w[specific_user role reporting_manager department_head].freeze
  REJECT_ACTIONS = %w[terminate send_back skip].freeze

  validates :step_order, presence: true, numericality: { greater_than: 0 },
            uniqueness: { scope: :workflow_definition_id }
  validates :approver_type, presence: true, length: { maximum: 50 }
  validates :action_on_reject, presence: true, inclusion: { in: REJECT_ACTIONS }
  validates :auto_escalation_hours, numericality: { greater_than: 0 }, allow_nil: true
end
