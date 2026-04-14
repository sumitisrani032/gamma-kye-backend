class EmployeeDocument < ApplicationRecord
  include BelongsToTenant

  DOCUMENT_TYPES = %w[id_proof address_proof education experience offer_letter relieving_letter payslip other].freeze

  belongs_to :employee
  belongs_to :attachment
  belongs_to :verified_by, class_name: "User", optional: true

  validates :document_type, presence: true, inclusion: { in: DOCUMENT_TYPES }
  validates :document_name, presence: true, length: { maximum: 255 }

  scope :verified, -> { where(verified: true) }
  scope :pending_verification, -> { where(verified: false) }

  def verify!(user)
    update!(verified: true, verified_by: user, verified_at: Time.current)
  end
end
