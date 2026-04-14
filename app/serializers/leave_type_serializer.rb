class LeaveTypeSerializer
  def self.basic(lt)
    { id: lt.id, name: lt.name, code: lt.code, is_paid: lt.is_paid,
      is_carry_forward: lt.is_carry_forward, is_encashable: lt.is_encashable,
      is_half_day_allowed: lt.is_half_day_allowed, is_active: lt.is_active, color_code: lt.color_code }
  end

  def self.detailed(lt)
    basic(lt).merge(description: lt.description, max_carry_forward_days: lt.max_carry_forward_days,
      max_encashment_days: lt.max_encashment_days, is_negative_balance_allowed: lt.is_negative_balance_allowed,
      max_negative_days: lt.max_negative_days, requires_attachment: lt.requires_attachment,
      min_days_before_application: lt.min_days_before_application, max_consecutive_days: lt.max_consecutive_days,
      gender_applicable: lt.gender_applicable, created_at: lt.created_at)
  end
end
