class EmployeeSerializer
  # Used internally by other serializers (leave requests, workflow instances, etc.)
  def self.basic(employee)
    { id: employee.id, employee_number: employee.employee_number,
      first_name: employee.first_name, last_name: employee.last_name, full_name: employee.full_name,
      email_official: employee.email_official, phone: employee.phone,
      designation: employee.designation ? DesignationSerializer.basic(employee.designation) : nil,
      department: employee.department ? { id: employee.department.id, name: employee.department.name } : nil,
      employment_status: employee.employment_status, profile_photo_url: employee.profile_photo_url }
  end

  # Used by /manage/employees (HR view — full access including user account)
  def self.detailed(employee)
    user = employee.user
    profile_full(employee).merge(
      user_account: {
        id: user.id,
        email: user.email,
        status: user.status,
        roles: user.roles.map { |r| { id: r.id, name: r.name, is_system_role: r.is_system_role } },
        last_login_at: user.last_login_at,
        mfa_enabled: user.mfa_enabled
      }
    )
  end

  # ── Directory & Profile serializers (field-level access) ──

  # Directory listing — minimal card data for the phonebook
  def self.directory(employee)
    { id: employee.id, employee_number: employee.employee_number,
      full_name: employee.full_name, email_official: employee.email_official,
      phone: employee.phone,
      designation: employee.designation&.name, department: employee.department&.name,
      location: employee.location&.name, profile_photo_url: employee.profile_photo_url }
  end

  # Public profile — what any employee can see about another employee
  # NO: personal email, DOB, marital status, blood group, bank, salary, documents, user account
  def self.profile_public(employee)
    { id: employee.id, employee_number: employee.employee_number,
      first_name: employee.first_name, last_name: employee.last_name, full_name: employee.full_name,
      email_official: employee.email_official, phone: employee.phone,
      profile_photo_url: employee.profile_photo_url,
      designation: employee.designation ? DesignationSerializer.basic(employee.designation) : nil,
      department: employee.department ? { id: employee.department.id, name: employee.department.name } : nil,
      location: employee.location ? LocationSerializer.basic(employee.location) : nil,
      reporting_manager: employee.reporting_manager ? directory(employee.reporting_manager) : nil,
      date_of_joining: employee.date_of_joining,
      employment_type: employee.employment_type,
      employment_status: employee.employment_status,
      work_mode: employee.work_mode }
  end

  # Full profile — what HR/Admin or the employee themselves can see
  # Includes all personal info, org details, everything except user_account (use detailed for that)
  def self.profile_full(employee)
    profile_public(employee).merge(
      user_id: employee.user_id, company_id: employee.company_id,
      grade: employee.grade ? GradeSerializer.basic(employee.grade) : nil,
      business_unit: employee.business_unit ? BusinessUnitSerializer.basic(employee.business_unit) : nil,
      direct_reports_count: employee.direct_reports.size,
      email_personal: employee.email_personal, date_of_birth: employee.date_of_birth,
      gender: employee.gender, marital_status: employee.marital_status, blood_group: employee.blood_group,
      nationality: employee.nationality,
      date_of_confirmation: employee.date_of_confirmation,
      probation_end_date: employee.probation_end_date,
      notice_period_days: employee.notice_period_days,
      date_of_exit: employee.date_of_exit, exit_reason: employee.exit_reason,
      onboarding_status: employee.onboarding_status,
      created_at: employee.created_at
    )
  end
end
