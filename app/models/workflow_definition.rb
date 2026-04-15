class WorkflowDefinition < ApplicationRecord
  include BelongsToTenant

  has_many :workflow_steps, -> { order(:step_order) }, dependent: :destroy
  has_many :workflow_instances, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 255 }
  validates :entity_type, presence: true, length: { maximum: 100 }

  scope :active, -> { where(is_active: true) }
  scope :for_entity, ->(type) { where(entity_type: type) }

  def active?
    is_active
  end

  def steps_count
    workflow_steps.size
  end
end
