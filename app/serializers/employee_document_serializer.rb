class EmployeeDocumentSerializer
  def self.basic(doc)
    { id: doc.id, document_type: doc.document_type, document_name: doc.document_name,
      description: doc.description, status: doc.status, verified: doc.verified,
      verified_at: doc.verified_at, rejection_reason: doc.rejection_reason,
      expires_at: doc.expires_at, attachment: AttachmentSerializer.basic(doc.attachment),
      document_requirement_id: doc.document_requirement_id, created_at: doc.created_at }
  end

  def self.detailed(doc)
    basic(doc).merge(
      verified_by: doc.verified_by ? UserSerializer.basic(doc.verified_by) : nil,
      document_requirement: doc.document_requirement ? DocumentRequirementSerializer.basic(doc.document_requirement) : nil,
      employee: EmployeeSerializer.basic(doc.employee)
    )
  end
end
