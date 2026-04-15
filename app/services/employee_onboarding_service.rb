class EmployeeOnboardingService
  class OnboardingError < StandardError; end

  class << self
    def onboard(employee_params:, personal_detail_params: nil, bank_detail_params: nil, user_id: nil, password: nil, password_confirmation: nil)
      employee = nil

      ActiveRecord::Base.transaction do
        is_existing_user = user_id.present?
        user = is_existing_user ? link_existing_user(user_id) : create_user_account(employee_params, password: password, password_confirmation: password_confirmation)

        onboarding_status = is_existing_user ? "active" : "invited"
        employee = create_employee(employee_params.merge(onboarding_status: onboarding_status), user)

        create_personal_detail(employee, personal_detail_params) if personal_detail_params.present?
        create_bank_detail(employee, bank_detail_params) if bank_detail_params.present?
        create_joining_event(employee)
        initialize_leave_balances(employee)
        assign_default_shift(employee)
      end

      employee
    end

    def complete_onboarding(employee)
      raise OnboardingError, "Already onboarded" if employee.onboarding_complete?

      employee.update!(onboarding_status: "active")

      NotificationService.notify(
        user: employee.user,
        title: "Welcome aboard!",
        body: "Your profile setup is complete. You can now use all features.",
        type: "system"
      )
    end

    def offboard(employee:, exit_date:, exit_reason:, performed_by:)
      ActiveRecord::Base.transaction do
        previous_data = { employment_status: employee.employment_status }

        employee.update!(
          employment_status: "relieved",
          date_of_exit: exit_date,
          exit_reason: exit_reason,
          status: "inactive"
        )

        EmployeeLifecycleEvent.create!(
          tenant: Current.tenant,
          employee: employee,
          event_type: "separation",
          event_date: exit_date,
          effective_date: exit_date,
          description: "Employee offboarded: #{exit_reason}",
          previous_data: previous_data,
          new_data: { employment_status: "relieved" },
          performed_by: performed_by
        )

        employee.user.update!(status: "inactive")
        employee.leave_requests.pending.update_all(status: "cancelled", cancelled_at: Time.current)
        employee.shift_assignments.current.update_all(effective_to: exit_date)
      end
    end

    private

    def link_existing_user(user_id)
      user = User.find(user_id)
      raise OnboardingError, "User already has an employee record" if user.employee.present?
      RbacSeedService.assign_role!(user, "Employee") unless user.has_role?("Employee")
      user
    end

    def create_user_account(params, password: nil, password_confirmation: nil)
      pwd = password.presence || SecureRandom.hex(12)
      pwd_confirm = password_confirmation.presence || pwd

      user = User.create!(
        email: params[:email_official],
        first_name: params[:first_name],
        last_name: params[:last_name],
        password: pwd,
        password_confirmation: pwd_confirm,
        tenant: Current.tenant
      )
      RbacSeedService.assign_role!(user, "Employee")
      user
    end

    def create_employee(params, user)
      Employee.create!(
        params.merge(
          user: user,
          tenant: Current.tenant,
          employee_number: generate_employee_number
        )
      )
    end

    def create_personal_detail(employee, params)
      EmployeePersonalDetail.create!(params.merge(employee: employee, tenant: Current.tenant))
    end

    def create_bank_detail(employee, params)
      EmployeeBankDetail.create!(params.merge(employee: employee, tenant: Current.tenant, is_primary: true))
    end

    def create_joining_event(employee)
      EmployeeLifecycleEvent.create!(
        tenant: Current.tenant,
        employee: employee,
        event_type: "joining",
        event_date: employee.date_of_joining,
        effective_date: employee.date_of_joining,
        description: "Employee joined the organization",
        new_data: {
          company_id: employee.company_id,
          department_id: employee.department_id,
          designation_id: employee.designation_id,
          grade_id: employee.grade_id
        },
        performed_by: Current.user
      )
    end

    def initialize_leave_balances(employee)
      year = Date.current.year
      LeaveType.active.each do |leave_type|
        policy = LeavePolicy.active.effective_on(Date.current)
                             .where(leave_type: leave_type)
                             .find { |p| p.applicable_to_employee?(employee) }
        next unless policy

        entitled = LeaveBalanceCalculator.calculate_entitlement(
          employee: employee, policy: policy, year: year
        )

        LeaveBalance.create!(
          tenant: Current.tenant,
          employee: employee,
          leave_type: leave_type,
          year: year,
          entitled: entitled,
          accrued: entitled,
          balance: entitled
        )
      end
    end

    def assign_default_shift(employee)
      default_shift = Shift.active.default_shift.first
      return unless default_shift

      ShiftAssignment.create!(
        tenant: Current.tenant,
        employee: employee,
        shift: default_shift,
        effective_from: employee.date_of_joining,
        assigned_by: Current.user
      )
    end

    def generate_employee_number
      prefix = extract_prefix
      digit_count = extract_digit_count

      # Find max number across ALL employee numbers (any prefix)
      all_numbers = Employee.unscoped.where(tenant_id: Current.tenant.id)
                            .pluck(:employee_number)

      max_num = all_numbers.filter_map { |n|
        match = n&.match(/\A[A-Za-z]+-0*(\d+)\z/)
        match ? match[1].to_i : nil
      }.max || 0

      "#{prefix}-#{(max_num + 1).to_s.rjust(digit_count, '0')}"
    end

    def extract_prefix
      fmt = Current.tenant.settings["employee_number_format"]
      return Current.tenant.settings["employee_number_prefix"] || "EMP" unless fmt.present?

      # Parse "NV-XXXXX" → "NV", "EMP-XXXXXX" → "EMP", "NOVA-XXX" → "NOVA"
      match = fmt.match(/\A([A-Za-z]+)-/i)
      match ? match[1].upcase : "EMP"
    end

    def extract_digit_count
      fmt = Current.tenant.settings["employee_number_format"]
      return 6 unless fmt.present?

      # Count X's in "NV-XXXXX" → 5, "EMP-XXXXXX" → 6
      x_count = fmt.scan(/X/i).length
      x_count > 0 ? x_count : 6
    end
  end
end
