class EmployeeSerializer
  def self.basic(employee)
    { id: employee.id, employee_number: employee.employee_number,
      first_name: employee.first_name, last_name: employee.last_name, full_name: employee.full_name,
      email_official: employee.email_official, phone: employee.phone,
      designation: employee.designation ? DesignationSerializer.basic(employee.designation) : nil,
      department: employee.department ? { id: employee.department.id, name: employee.department.name } : nil,
      employment_status: employee.employment_status, profile_photo_url: employee.profile_photo_url }
  end

  def self.detailed(employee)
    user = employee.user
    basic(employee).merge(
      user_id: employee.user_id, company_id: employee.company_id,
      grade: employee.grade ? GradeSerializer.basic(employee.grade) : nil,
      location: employee.location ? LocationSerializer.basic(employee.location) : nil,
      business_unit: employee.business_unit ? BusinessUnitSerializer.basic(employee.business_unit) : nil,
      reporting_manager: employee.reporting_manager ? basic(employee.reporting_manager) : nil,
      direct_reports_count: employee.direct_reports.size,
      email_personal: employee.email_personal, date_of_birth: employee.date_of_birth,
      gender: employee.gender, marital_status: employee.marital_status, blood_group: employee.blood_group,
      nationality: employee.nationality, date_of_joining: employee.date_of_joining,
      date_of_confirmation: employee.date_of_confirmation, employment_type: employee.employment_type,
      notice_period_days: employee.notice_period_days, date_of_exit: employee.date_of_exit,
      exit_reason: employee.exit_reason,
      # User account info (so frontend doesn't need separate /manage/users call)
      user_account: {
        id: user.id,
        email: user.email,
        status: user.status,
        roles: user.roles.map { |r| { id: r.id, name: r.name, is_system_role: r.is_system_role } },
        last_login_at: user.last_login_at,
        mfa_enabled: user.mfa_enabled
      },
      created_at: employee.created_at
    )
  end

  def self.directory(employee)
    { id: employee.id, employee_number: employee.employee_number,
      full_name: employee.full_name, email_official: employee.email_official, phone: employee.phone,
      designation: employee.designation&.name, department: employee.department&.name,
      location: employee.location&.name, profile_photo_url: employee.profile_photo_url }
  end
end
