class PolicyAcknowledgement < ApplicationRecord
  include BelongsToTenant

  STATUSES = %w[pending acknowledged].freeze

  belongs_to :policy_document
  belongs_to :employee

  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :employee_id, uniqueness: { scope: :policy_document_id }

  scope :pending, -> { where(status: "pending") }
  scope :acknowledged, -> { where(status: "acknowledged") }

  def acknowledge!(ip_address: nil)
    update!(status: "acknowledged", acknowledged_at: Time.current, ip_address: ip_address)
  end
end
