class ShiftAssignmentService
  class << self
    def assign(employee_id:, shift_id:, effective_from:, assigned_by:)
      effective_from = Date.parse(effective_from.to_s)

      ActiveRecord::Base.transaction do
        end_active_assignments(employee_id, effective_from)

        ShiftAssignment.create!(
          tenant: Current.tenant,
          employee_id: employee_id,
          shift_id: shift_id,
          effective_from: effective_from,
          assigned_by: assigned_by
        )
      end
    end

    private

    def end_active_assignments(employee_id, new_from)
      ShiftAssignment.where(employee_id: employee_id, tenant: Current.tenant)
                     .where(effective_to: nil)
                     .or(ShiftAssignment.where(employee_id: employee_id, tenant: Current.tenant)
                                        .where("effective_to >= ?", new_from))
                     .update_all(effective_to: new_from - 1.day)
    end
  end
end
