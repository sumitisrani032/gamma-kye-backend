class EmployeeCustomFieldDefinition < ApplicationRecord
  include BelongsToTenant

  FIELD_TYPES = %w[text number date boolean select multi_select].freeze

  has_many :field_values, class_name: "EmployeeCustomFieldValue", foreign_key: :field_definition_id, dependent: :destroy

  validates :field_name, presence: true, length: { maximum: 255 }
  validates :field_key, presence: true, length: { maximum: 100 }, uniqueness: { scope: :tenant_id }
  validates :field_type, presence: true, inclusion: { in: FIELD_TYPES }

  scope :active, -> { where(is_active: true) }
  scope :ordered, -> { order(:display_order) }
end
