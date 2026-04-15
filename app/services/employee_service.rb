class EmployeeService
  class << self
    def promote(employee:, new_designation_id: nil, new_grade_id: nil, effective_date:, remarks: nil, performed_by:)
      previous_data = {}
      new_data = {}

      ActiveRecord::Base.transaction do
        if new_designation_id
          previous_data[:designation_id] = employee.designation_id
          new_data[:designation_id] = new_designation_id
          employee.designation_id = new_designation_id
        end

        if new_grade_id
          previous_data[:grade_id] = employee.grade_id
          new_data[:grade_id] = new_grade_id
          employee.grade_id = new_grade_id
        end

        employee.save!

        EmployeeLifecycleEvent.create!(
          tenant: Current.tenant,
          employee: employee,
          event_type: "promotion",
          event_date: Date.current,
          effective_date: effective_date,
          description: "Promoted",
          previous_data: previous_data,
          new_data: new_data,
          remarks: remarks,
          performed_by: performed_by
        )
      end
    end

    def transfer(employee:, new_department_id: nil, new_location_id: nil, new_company_id: nil, effective_date:, remarks: nil, performed_by:)
      previous_data = {}
      new_data = {}

      ActiveRecord::Base.transaction do
        if new_department_id
          previous_data[:department_id] = employee.department_id
          new_data[:department_id] = new_department_id
          employee.department_id = new_department_id
        end

        if new_location_id
          previous_data[:location_id] = employee.location_id
          new_data[:location_id] = new_location_id
          employee.location_id = new_location_id
        end

        if new_company_id
          previous_data[:company_id] = employee.company_id
          new_data[:company_id] = new_company_id
          employee.company_id = new_company_id
        end

        employee.save!

        EmployeeLifecycleEvent.create!(
          tenant: Current.tenant,
          employee: employee,
          event_type: "transfer",
          event_date: Date.current,
          effective_date: effective_date,
          description: "Transferred",
          previous_data: previous_data,
          new_data: new_data,
          remarks: remarks,
          performed_by: performed_by
        )
      end
    end

    def change_reporting_manager(employee:, new_manager_id:, effective_date:, performed_by:)
      previous_data = { reporting_manager_id: employee.reporting_manager_id }
      new_data = { reporting_manager_id: new_manager_id }

      ActiveRecord::Base.transaction do
        employee.update!(reporting_manager_id: new_manager_id)

        EmployeeLifecycleEvent.create!(
          tenant: Current.tenant,
          employee: employee,
          event_type: "manager_change",
          event_date: Date.current,
          effective_date: effective_date,
          previous_data: previous_data,
          new_data: new_data,
          performed_by: performed_by
        )
      end
    end
  end
end
