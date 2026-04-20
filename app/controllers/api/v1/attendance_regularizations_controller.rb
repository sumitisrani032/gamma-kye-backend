module Api
  module V1
    class AttendanceRegularizationsController < Api::BaseController
      def index
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        regularizations = employee.attendance_regularizations.includes(:attendance_record).order(created_at: :desc)

        render_success(regularizations: regularizations.map { |r|
          { id: r.id, date: r.attendance_record.date, original_clock_in: r.original_clock_in,
            original_clock_out: r.original_clock_out, requested_clock_in: r.requested_clock_in,
            requested_clock_out: r.requested_clock_out, reason: r.reason, status: r.status,
            created_at: r.created_at }
        })
      end

      def show
        regularization = AttendanceRegularization.find(params[:id])
        render_success(regularization: {
          id: regularization.id, date: regularization.attendance_record.date,
          original_clock_in: regularization.original_clock_in, original_clock_out: regularization.original_clock_out,
          requested_clock_in: regularization.requested_clock_in, requested_clock_out: regularization.requested_clock_out,
          reason: regularization.reason, status: regularization.status,
          workflow_instance_id: regularization.workflow_instance_id, created_at: regularization.created_at
        })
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

        render_created(message: "Regularization request submitted", regularization: { id: regularization.id, status: regularization.status })
      rescue AttendanceRegularizationService::RegularizationError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def cancel
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        regularization = employee.attendance_regularizations.find(params[:id])

        unless regularization.status == "pending"
          return render_error("Only pending regularizations can be cancelled", status: :unprocessable_entity)
        end

        regularization.update!(status: "cancelled")
        if regularization.workflow_instance
          WorkflowService.cancel(instance: regularization.workflow_instance)
        end

        render_success(message: "Regularization cancelled")
      end
    end
  end
end
