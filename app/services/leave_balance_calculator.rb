class LeaveBalanceCalculator
  class << self
    def calculate_entitlement(employee:, policy:, year:)
      quota = policy.annual_quota

      if policy.prorate_on_joining && employee.date_of_joining.year == year
        quota = prorate(quota, employee.date_of_joining, policy.proration_basis, year)
      end

      quota.round(1)
    end

    def calculate_leave_days(employee:, start_date:, end_date:, start_half: nil, end_half: nil)
      days = 0.0

      (start_date..end_date).each do |date|
        next if HolidayService.holiday?(employee: employee, date: date)
        next if HolidayService.weekly_off?(employee: employee, date: date)

        if date == start_date && start_half.present?
          days += 0.5
        elsif date == end_date && end_half.present?
          days += 0.5
        else
          days += 1.0
        end
      end

      days
    end

    def available_balance(employee:, leave_type:, year: Date.current.year)
      balance = LeaveBalance.find_by(employee: employee, leave_type: leave_type, year: year)
      return 0 unless balance

      balance.available - pending_days(employee: employee, leave_type: leave_type, year: year)
    end

    # Days locked by pending leave requests. Must be subtracted from available
    # balance to prevent over-allocation through concurrent requests.
    def pending_days(employee:, leave_type:, year: Date.current.year)
      LeaveRequest.where(employee: employee, leave_type: leave_type, status: "pending")
                  .where("EXTRACT(YEAR FROM start_date) = ?", year)
                  .sum(:number_of_days).to_f
    end

    def accrue_monthly(employee:, leave_type:, policy:, year:, month:)
      balance = LeaveBalance.find_or_initialize_by(
        tenant: Current.tenant,
        employee: employee,
        leave_type: leave_type,
        year: year
      )

      monthly_amount = case policy.accrual_type
      when "monthly" then policy.monthly_accrual || (policy.annual_quota / 12.0)
      when "quarterly" then (month % 3 == 1) ? (policy.annual_quota / 4.0) : 0
      when "annual" then (month == 1) ? policy.annual_quota : 0
      end

      balance.accrued = (balance.accrued || 0) + monthly_amount
      balance.recalculate!
    end

    def carry_forward(employee:, leave_type:, from_year:, to_year:)
      return unless leave_type.is_carry_forward

      old_balance = LeaveBalance.find_by(employee: employee, leave_type: leave_type, year: from_year)
      return unless old_balance

      carry = [ old_balance.balance, leave_type.max_carry_forward_days ].compact.min
      carry = [ carry, 0 ].max

      new_balance = LeaveBalance.find_or_initialize_by(
        tenant: Current.tenant,
        employee: employee,
        leave_type: leave_type,
        year: to_year
      )
      new_balance.carry_forwarded = carry
      new_balance.recalculate!
    end

    private

    def prorate(annual_quota, joining_date, basis, year)
      year_start = Date.new(year, 1, 1)
      year_end = Date.new(year, 12, 31)

      case basis
      when "calendar_days"
        remaining_days = (year_end - joining_date + 1).to_f
        total_days = (year_end - year_start + 1).to_f
        annual_quota * (remaining_days / total_days)
      when "working_days"
        remaining_months = 12 - joining_date.month + 1
        annual_quota * (remaining_months / 12.0)
      when "15th_cutoff"
        month = joining_date.day <= 15 ? joining_date.month : joining_date.month + 1
        remaining_months = [ 12 - month + 1, 0 ].max
        annual_quota * (remaining_months / 12.0)
      else
        annual_quota
      end
    end
  end
end
