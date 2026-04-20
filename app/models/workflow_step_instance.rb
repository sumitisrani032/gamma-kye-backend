class WorkflowStepInstance < ApplicationRecord
  belongs_to :workflow_instance
  belongs_to :workflow_step
  belongs_to :assigned_to, class_name: "User", optional: true

  STATUSES = %w[pending approved rejected skipped escalated].freeze

  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :pending, -> { where(status: "pending") }

  def pending?
    status == "pending"
  end

  def acted?
    acted_at.present?
  end
end
