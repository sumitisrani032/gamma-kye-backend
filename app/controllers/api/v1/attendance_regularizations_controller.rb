module Api
  module V1
    class AttendanceRegularizationsController < Api::BaseController
      def index
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        regularizations = employee.attendance_regularizations
                                  .includes(:attendance_record)
                                  .order(created_at: :desc)

        render_success(regularizations: regularizations.map { |r| AttendanceRegularizationSerializer.basic(r) })
      end

      def show
        regularization = AttendanceRegularization.includes(:attendance_record).find(params[:id])
        render_success(regularization: AttendanceRegularizationSerializer.detailed(regularization))
      end

      def create
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        record = employee.attendance_records.find(params[:attendance_record_id])

        regularization = AttendanceRegularizationService.request(
          employee: employee,
          attendance_record: record,
          clock_in: Time.parse(params[:requested_clock_in]),
          clock_out: Time.parse(params[:requested_clock_out]),
          reason: params[:reason]
        )

        render_created(
          message: "Regularization request submitted",
          regularization: AttendanceRegularizationSerializer.detailed(regularization)
        )
      rescue AttendanceRegularizationService::RegularizationError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def cancel
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        regularization = employee.attendance_regularizations.find(params[:id])
        AttendanceRegularizationService.cancel(regularization: regularization, reason: params[:reason])

        render_success(
          message: "Regularization cancelled",
          regularization: AttendanceRegularizationSerializer.basic(regularization.reload)
        )
      rescue AttendanceRegularizationService::RegularizationError => e
        render_error(e.message, status: :unprocessable_entity)
      end
    end
  end
end
