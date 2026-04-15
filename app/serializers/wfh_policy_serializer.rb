class WfhPolicySerializer
  def self.basic(policy)
    { id: policy.id, name: policy.name,
      requires_approval: policy.requires_approval,
      max_wfh_per_month: policy.max_wfh_per_month,
      applicable_to: policy.applicable_to,
      priority: policy.priority,
      is_active: policy.is_active,
      effective_from: policy.effective_from, effective_to: policy.effective_to }
  end

  def self.detailed(policy)
    basic(policy).merge(
      description: policy.description,
      min_days_advance: policy.min_days_advance,
      allowed_on_probation: policy.allowed_on_probation,
      allowed_days: policy.allowed_days,
      applicable_ids: policy.applicable_ids,
      created_at: policy.created_at
    )
  end

  # What the employee sees — no internal fields like applicable_ids
  def self.employee_view(policy)
    { id: policy.id, name: policy.name,
      requires_approval: policy.requires_approval,
      max_wfh_per_month: policy.max_wfh_per_month,
      min_days_advance: policy.min_days_advance,
      allowed_on_probation: policy.allowed_on_probation,
      allowed_days: policy.allowed_days }
  end
end
