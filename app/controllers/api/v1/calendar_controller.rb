module Api
  module V1
    class CalendarController < Api::BaseController
      before_action :set_employee

      def monthly
        result = CalendarService.monthly(
          employee: @employee,
          year: params.fetch(:year, Date.current.year).to_i,
          month: params.fetch(:month, Date.current.month).to_i
        )
        render_success(result)
      end

      def holidays
        year = params.fetch(:year, Date.current.year).to_i
        render_success(year: year, holidays: CalendarService.holidays_for_year(employee: @employee, year: year))
      end

      def upcoming
        limit = [ params.fetch(:limit, 5).to_i, 20 ].min
        render_success(holidays: CalendarService.upcoming_holidays(employee: @employee, limit: limit))
      end

      private

      def set_employee
        @employee = current_user.employee
        render_error("Employee profile not found", status: :not_found) unless @employee
      end
    end
  end
end
