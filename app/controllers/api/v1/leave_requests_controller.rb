module Api
  module V1
    class LeaveRequestsController < Api::BaseController
      def index
        scope = authorization_scope("leave_request", "read")
        my_employee = current_user.employee

        requests = LeaveRequest.includes(employee: [ :designation, :department ], leave_type: []).order(created_at: :desc)

        case scope
        when "global"
          # see all
        when "department"
          dept_emp_ids = Employee.in_department(my_employee&.department_id).pluck(:id)
          requests = requests.where(employee_id: dept_emp_ids)
        when "team"
          team_ids = Employee.reporting_to(my_employee&.id).pluck(:id) + [ my_employee&.id ].compact
          requests = requests.where(employee_id: team_ids)
        when "self"
          requests = requests.for_employee(my_employee&.id)
        end

        requests = requests.where(status: params[:status]) if params[:status].present?
        requests = requests.for_employee(params[:employee_id]) if params[:employee_id].present?

        paged, pagination = paginate(requests)
        render_success(
          leave_requests: paged.map { |r| LeaveRequestSerializer.basic(r) },
          pagination: pagination
        )
      end

      def show
        request = LeaveRequest.find(params[:id])
        render_success(leave_request: LeaveRequestSerializer.detailed(request))
      end

      def create
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        leave_request = LeaveService.apply(
          employee: employee,
          leave_type_id: params[:leave_type_id],
          start_date: Date.parse(params[:start_date]),
          end_date: Date.parse(params[:end_date]),
          start_half: params[:start_half],
          end_half: params[:end_half],
          reason: params[:reason]
        )

        render_created(
          message: "Leave request submitted",
          leave_request: LeaveRequestSerializer.detailed(leave_request)
        )
      rescue LeaveService::LeaveError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def cancel
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        request = employee.leave_requests.find(params[:id])
        LeaveService.cancel(leave_request: request, reason: params[:reason])
        render_success(message: "Leave request cancelled", leave_request: LeaveRequestSerializer.basic(request.reload))
      rescue LeaveService::LeaveError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def balances
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        year = params.fetch(:year, Date.current.year).to_i
        balances = employee.leave_balances.includes(:leave_type).for_year(year)
        render_success(leave_balances: balances.map { |b| LeaveBalanceSerializer.basic(b) })
      end
    end
  end
end
