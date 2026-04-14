class EmployeeDocumentSerializer
  def self.basic(doc)
    { id: doc.id, document_type: doc.document_type, document_name: doc.document_name,
      description: doc.description, verified: doc.verified, verified_at: doc.verified_at,
      expires_at: doc.expires_at, attachment: AttachmentSerializer.basic(doc.attachment), created_at: doc.created_at }
  end
end
