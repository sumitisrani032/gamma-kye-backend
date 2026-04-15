class DocumentRequirementSerializer
  def self.basic(req)
    { id: req.id, name: req.name, document_type: req.document_type,
      description: req.description, is_mandatory: req.is_mandatory,
      is_active: req.is_active, has_expiry: req.has_expiry,
      applicable_to: req.applicable_to, applicable_ids: req.applicable_ids,
      allowed_file_types: req.allowed_file_types,
      max_file_size_mb: req.max_file_size_mb }
  end
end
