class LeavePolicySerializer
  def self.basic(policy)
    { id: policy.id, name: policy.name, leave_type_id: policy.leave_type_id,
      accrual_type: policy.accrual_type, annual_quota: policy.annual_quota,
      applicable_to: policy.applicable_to, is_active: policy.is_active,
      effective_from: policy.effective_from, effective_to: policy.effective_to }
  end

  def self.detailed(policy)
    basic(policy).merge(monthly_accrual: policy.monthly_accrual,
      prorate_on_joining: policy.prorate_on_joining, prorate_on_exit: policy.prorate_on_exit,
      proration_basis: policy.proration_basis, applicable_ids: policy.applicable_ids,
      min_days_per_request: policy.min_days_per_request, max_days_per_request: policy.max_days_per_request,
      requires_approval: policy.requires_approval, advance_days_required: policy.advance_days_required,
      created_at: policy.created_at)
  end
end
