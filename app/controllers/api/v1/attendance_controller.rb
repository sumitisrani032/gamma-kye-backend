module Api
  module V1
    class AttendanceController < Api::BaseController
      def index
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        records = employee.attendance_records.order(date: :desc)
        records = records.for_month(params[:year].to_i, params[:month].to_i) if params[:year].present? && params[:month].present?
        records = records.limit(params.fetch(:limit, 31).to_i)

        render_success(attendance_records: records.map { |r| AttendanceRecordSerializer.basic(r) })
      end

      def today
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        record = employee.attendance_records.for_date(Date.current).includes(:sessions).first

        render_success(
          state: AttendanceService.current_state(employee: employee),
          attendance: record ? AttendanceRecordSerializer.detailed(record) : nil
        )
      end

      def clock_in
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        record = AttendanceService.clock_in(
          employee: employee,
          timestamp: params[:timestamp] ? Time.parse(params[:timestamp]) : Time.current,
          source: params.fetch(:source, "web")
        )
        render_success(message: "Clocked in", attendance: AttendanceRecordSerializer.basic(record))
      rescue AttendanceService::AttendanceError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def clock_out
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        record = AttendanceService.clock_out(
          employee: employee,
          timestamp: params[:timestamp] ? Time.parse(params[:timestamp]) : Time.current
        )
        render_success(message: "Clocked out", attendance: AttendanceRecordSerializer.basic(record))
      rescue AttendanceService::AttendanceError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def monthly_summary
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        year = params.fetch(:year, Date.current.year).to_i
        month = params.fetch(:month, Date.current.month).to_i
        summary = AttendanceService.generate_monthly_summary(employee: employee, year: year, month: month)
        render_success(attendance_summary: AttendanceSummarySerializer.basic(summary))
      end
    end
  end
end
