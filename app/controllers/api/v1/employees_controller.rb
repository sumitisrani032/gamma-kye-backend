module Api
  module V1
    class EmployeesController < Api::BaseController
      before_action -> { authorize!("employee", "read") }

      def index
        scope = authorization_scope("employee", "read")
        employees = Employee.includes(:designation, :department, :location).active

        case scope
        when "global"
          # see all
        when "department"
          my_employee = current_user.employee
          employees = employees.in_department(my_employee&.department_id) if my_employee
        when "team"
          my_employee = current_user.employee
          employees = employees.reporting_to(my_employee&.id) if my_employee
        when "self"
          employees = employees.where(user: current_user)
        end

        employees = employees.in_department(params[:department_id]) if params[:department_id].present?

        render_success(employees: employees.map { |e| EmployeeSerializer.directory(e) })
      end

      def show
        employee = Employee.find(params[:id])
        render_success(employee: EmployeeSerializer.detailed(employee))
      end
    end
  end
end
