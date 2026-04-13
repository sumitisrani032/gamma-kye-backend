class AttachmentSerializer
  def self.basic(attachment)
    {
      id: attachment.id,
      file_name: attachment.file_name,
      file_type: attachment.file_type,
      file_size: attachment.file_size,
      entity_type: attachment.entity_type,
      entity_id: attachment.entity_id,
      uploaded_by: UserSerializer.basic(attachment.uploaded_by),
      created_at: attachment.created_at
    }
  end
end
