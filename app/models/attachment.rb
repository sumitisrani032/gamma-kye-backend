class Attachment < ApplicationRecord
  include BelongsToTenant

  belongs_to :uploaded_by, class_name: "User"

  validates :file_name, presence: true, length: { maximum: 255 }
  validates :s3_key, presence: true
  validates :file_type, length: { maximum: 50 }, allow_nil: true
  validates :file_size, numericality: { greater_than: 0 }, allow_nil: true

  scope :for_entity, ->(type, id) { where(entity_type: type, entity_id: id) }

  def image?
    file_type&.start_with?("image/")
  end

  def extension
    File.extname(file_name).delete(".")
  end
end
