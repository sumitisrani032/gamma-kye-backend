class AuditLog < ApplicationRecord
  include BelongsToTenant

  belongs_to :user, optional: true

  validates :action, presence: true, length: { maximum: 50 }
  validates :resource_type, presence: true, length: { maximum: 100 }

  scope :recent, -> { order(created_at: :desc) }
  scope :for_resource, ->(type, id) { where(resource_type: type, resource_id: id) }
  scope :by_user, ->(user_id) { where(user_id: user_id) }
  scope :by_action, ->(action) { where(action: action) }
end
