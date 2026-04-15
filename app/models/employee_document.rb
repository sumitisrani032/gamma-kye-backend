class EmployeeDocument < ApplicationRecord
  include BelongsToTenant
  include Auditable

  DOCUMENT_TYPES = %w[id_proof address_proof education experience offer_letter relieving_letter payslip pan aadhaar passport bank_proof other].freeze
  STATUSES = %w[pending verified rejected expired].freeze

  belongs_to :employee
  belongs_to :attachment
  belongs_to :verified_by, class_name: "User", optional: true
  belongs_to :document_requirement, optional: true

  validates :document_type, presence: true, inclusion: { in: DOCUMENT_TYPES }
  validates :document_name, presence: true, length: { maximum: 255 }
  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :verified, -> { where(status: "verified") }
  scope :pending_verification, -> { where(status: "pending") }
  scope :rejected, -> { where(status: "rejected") }
  scope :for_requirement, ->(req_id) { where(document_requirement_id: req_id) }

  def verify!(user)
    update!(verified: true, status: "verified", verified_by: user, verified_at: Time.current, rejection_reason: nil)
  end

  def reject!(user, reason)
    update!(verified: false, status: "rejected", verified_by: user, verified_at: Time.current, rejection_reason: reason)
  end
end
