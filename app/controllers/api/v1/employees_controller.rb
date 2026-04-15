module Api
  module V1
    class EmployeesController < Api::BaseController
      # Directory is accessible to all authenticated users — it's a company phonebook.
      # Field-level access is controlled by the serializer, not by hiding employees.

      def index
        employees = Employee.includes(:designation, :department, :location).active

        # Tenant-level visibility config (optional override from tenant settings)
        visibility = Current.tenant.settings["employee_directory_visibility"] || "all"

        case visibility
        when "department_only"
          my_employee = current_user.employee
          if my_employee
            employees = employees.in_department(my_employee.department_id)
          end
        when "team_only"
          my_employee = current_user.employee
          if my_employee
            team_ids = Employee.reporting_to(my_employee.id).pluck(:id) + [my_employee.id]
            employees = employees.where(id: team_ids)
          end
        end
        # "all" → no filtering, everyone sees everyone (default, like Keka)

        # Search (name, email, employee number)
        if params[:search].present?
          term = "%#{params[:search].downcase}%"
          employees = employees.where(
            "LOWER(first_name) LIKE ? OR LOWER(last_name) LIKE ? OR LOWER(email_official) LIKE ? OR LOWER(employee_number) LIKE ?",
            term, term, term, term
          )
        end

        # Filters
        employees = employees.in_department(params[:department_id]) if params[:department_id].present?
        employees = employees.where(location_id: params[:location_id]) if params[:location_id].present?
        employees = employees.where(designation_id: params[:designation_id]) if params[:designation_id].present?

        # Pagination
        page = [params.fetch(:page, 1).to_i, 1].max
        per_page = [[params.fetch(:per_page, 25).to_i, 1].max, 100].min
        total = employees.count
        employees = employees.order(:first_name, :last_name)
                             .offset((page - 1) * per_page)
                             .limit(per_page)

        render_success(
          employees: employees.map { |e| EmployeeSerializer.directory(e) },
          pagination: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        )
      end

      def show
        employee = Employee.find(params[:id])
        scope = authorization_scope("employee", "read")
        is_self = current_user.employee&.id == employee.id

        # Field-level access: global scope or self → full profile; others → public only
        serialized = if scope == "global" || is_self
                       EmployeeSerializer.profile_full(employee)
                     else
                       EmployeeSerializer.profile_public(employee)
                     end

        render_success(employee: serialized)
      end
    end
  end
end
