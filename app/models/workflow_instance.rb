class WorkflowInstance < ApplicationRecord
  include BelongsToTenant

  belongs_to :workflow_definition
  belongs_to :initiated_by, class_name: "User"
  has_many :workflow_step_instances, dependent: :destroy

  STATUSES = %w[pending in_progress approved rejected cancelled].freeze

  validates :entity_type, presence: true, length: { maximum: 100 }
  validates :entity_id, presence: true
  validates :current_step_order, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :active, -> { where(status: %w[pending in_progress]) }
  scope :for_entity, ->(type, id) { where(entity_type: type, entity_id: id) }

  def completed?
    status.in?(%w[approved rejected cancelled])
  end

  def current_step_instance
    workflow_step_instances
      .joins(:workflow_step)
      .where(workflow_steps: { step_order: current_step_order })
      .order(created_at: :desc)
      .first
  end
end
