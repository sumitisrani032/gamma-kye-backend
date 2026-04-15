module Api
  module V1
    module Manage
      class EmployeesController < Api::BaseController
        before_action -> { authorize!("employee", "read", scope: "department") }, only: [ :index, :show ]
        before_action -> { authorize!("employee", "create") }, only: [ :create ]
        before_action -> { authorize!("employee", "update", scope: "department") }, only: [ :update ]
        before_action -> { authorize!("employee", "update", scope: "global") }, only: [ :promote, :transfer, :change_manager, :update_account, :set_password ]
        before_action -> { authorize!("employee", "delete") }, only: [ :offboard ]
        before_action -> { authorize!("role", "assign") }, only: [ :assign_role, :remove_role ]
        before_action :set_employee, only: [ :show, :update, :promote, :transfer, :change_manager, :offboard, :assign_role, :remove_role, :update_account, :set_password ]

        def index
          scope = authorization_scope("employee", "read")
          employees = Employee.includes(:designation, :department, :location)
          employees = employees.active if params[:active] == "true"

          case scope
          when "global"
            # see all
          when "department"
            my_employee = current_user.employee
            employees = employees.in_department(my_employee&.department_id) if my_employee
          when "team"
            my_employee = current_user.employee
            employees = employees.reporting_to(my_employee&.id) if my_employee
          end

          employees = employees.in_department(params[:department_id]) if params[:department_id].present?

          render_success(employees: employees.map { |e| EmployeeSerializer.basic(e) })
        end

        def show
          render_success(employee: EmployeeSerializer.detailed(@employee))
        end

        def create
          employee = EmployeeOnboardingService.onboard(
            employee_params: employee_params,
            personal_detail_params: params[:personal_detail]&.permit!,
            bank_detail_params: params[:bank_detail]&.permit!,
            user_id: params[:user_id],
            password: params[:password],
            password_confirmation: params[:password_confirmation]
          )

          render_created(message: "Employee onboarded", employee: EmployeeSerializer.detailed(employee))
        rescue EmployeeOnboardingService::OnboardingError => e
          render_error(e.message, status: :unprocessable_entity)
        end

        def update
          @employee.update!(employee_params)
          render_success(message: "Employee updated", employee: EmployeeSerializer.detailed(@employee))
        end

        def promote
          EmployeeService.promote(
            employee: @employee,
            new_designation_id: params[:designation_id],
            new_grade_id: params[:grade_id],
            effective_date: params[:effective_date],
            remarks: params[:remarks],
            performed_by: current_user
          )
          render_success(message: "Employee promoted", employee: EmployeeSerializer.detailed(@employee.reload))
        end

        def transfer
          EmployeeService.transfer(
            employee: @employee,
            new_department_id: params[:department_id],
            new_location_id: params[:location_id],
            new_company_id: params[:company_id],
            effective_date: params[:effective_date],
            remarks: params[:remarks],
            performed_by: current_user
          )
          render_success(message: "Employee transferred", employee: EmployeeSerializer.detailed(@employee.reload))
        end

        def change_manager
          EmployeeService.change_reporting_manager(
            employee: @employee,
            new_manager_id: params[:reporting_manager_id],
            effective_date: params[:effective_date],
            performed_by: current_user
          )
          render_success(message: "Reporting manager changed", employee: EmployeeSerializer.detailed(@employee.reload))
        end

        def offboard
          EmployeeOnboardingService.offboard(
            employee: @employee,
            exit_date: params[:exit_date],
            exit_reason: params[:exit_reason],
            performed_by: current_user
          )
          render_success(message: "Employee offboarded", employee: EmployeeSerializer.detailed(@employee.reload))
        end

        # Role management via employee (so HR doesn't need separate Users page)
        def assign_role
          role = Role.find(params[:role_id])
          RbacSeedService.assign_role!(@employee.user, role.name)
          render_success(message: "Role '#{role.name}' assigned", employee: EmployeeSerializer.detailed(@employee.reload))
        end

        def remove_role
          user = @employee.user
          user_role = user.user_roles.find_by(role_id: params[:role_id])
          return render_error("Employee does not have this role", status: :not_found) unless user_role

          admin_count = UserRole.joins(:role)
                               .where(roles: { name: "Tenant Admin", tenant_id: Current.tenant.id }).count
          if user_role.role.name == "Tenant Admin" && admin_count <= 1
            return render_error("Cannot remove the last Tenant Admin", status: :forbidden)
          end

          user_role.destroy!
          AuthorizationService.invalidate_cache(user)
          render_success(message: "Role removed", employee: EmployeeSerializer.detailed(@employee.reload))
        end

        def update_account
          user = @employee.user
          return render_error("Cannot deactivate your own account", status: :forbidden) if user.id == current_user.id && params[:status] != "active"

          user.update!(params.permit(:status))
          render_success(message: "Account updated", employee: EmployeeSerializer.detailed(@employee.reload))
        end

        def set_password
          user = @employee.user
          user.update!(password: params[:password], password_confirmation: params[:password_confirmation])
          render_success(message: "Password set successfully")
        end

        private

        def set_employee = @employee = Employee.find(params[:id])

        def employee_params
          params.require(:employee).permit(:first_name, :last_name, :middle_name, :email_official,
            :email_personal, :phone, :date_of_birth, :gender, :marital_status, :blood_group,
            :nationality, :company_id, :department_id, :designation_id, :grade_id, :location_id,
            :business_unit_id, :reporting_manager_id, :date_of_joining, :date_of_confirmation,
            :probation_end_date, :employment_type, :employment_status, :notice_period_days,
            :profile_photo_url)
        end
      end
    end
  end
end
