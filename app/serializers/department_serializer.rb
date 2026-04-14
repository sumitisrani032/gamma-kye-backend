class DepartmentSerializer
  def self.basic(dept)
    { id: dept.id, name: dept.name, code: dept.code, company_id: dept.company_id,
      parent_department_id: dept.parent_department_id, head_employee_id: dept.head_employee_id,
      status: dept.status, employees_count: dept.employees.size }
  end

  def self.detailed(dept)
    basic(dept).merge(
      description: dept.description,
      head_employee: dept.head_employee ? EmployeeSerializer.basic(dept.head_employee) : nil,
      sub_departments: dept.sub_departments.map { |d| basic(d) },
      created_at: dept.created_at
    )
  end
end
