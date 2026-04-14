class PolicyDocumentSerializer
  def self.basic(doc)
    { id: doc.id, title: doc.title, category: doc.category, status: doc.status,
      description: doc.description, effective_date: doc.effective_date,
      expiry_date: doc.expiry_date, version_number: doc.version_number,
      acknowledgement_required: doc.acknowledgement_required,
      published_at: doc.published_at, created_at: doc.created_at }
  end

  def self.detailed(doc)
    basic(doc).merge(
      attachment: AttachmentSerializer.basic(doc.attachment),
      published_by: doc.published_by ? UserSerializer.basic(doc.published_by) : nil,
      applicable_to: doc.applicable_to, applicable_ids: doc.applicable_ids,
      previous_version_id: doc.previous_version_id,
      acknowledgement_stats: doc.acknowledgement_stats
    )
  end

  def self.employee_view(doc, acknowledgement = nil)
    basic(doc).merge(
      attachment: AttachmentSerializer.basic(doc.attachment),
      acknowledgement_status: acknowledgement&.status || "not_applicable",
      acknowledged_at: acknowledgement&.acknowledged_at
    )
  end
end
