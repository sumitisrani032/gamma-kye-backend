module Api
  module V1
    module Manage
      class HolidaysController < Api::BaseController
        before_action -> { authorize!("holiday_calendar", "update") }
        before_action :set_calendar

        def index
          render_success(holidays: @calendar.holidays.order(:date).map { |h|
            { id: h.id, name: h.name, date: h.date, holiday_type: h.holiday_type,
              is_half_day: h.is_half_day, description: h.description }
          })
        end

        def create
          holiday = @calendar.holidays.create!(holiday_params.merge(tenant: Current.tenant))
          render_created(message: "Holiday added", holiday: { id: holiday.id, name: holiday.name, date: holiday.date, holiday_type: holiday.holiday_type })
        end

        def update
          holiday = @calendar.holidays.find(params[:id])
          holiday.update!(holiday_params)
          render_success(message: "Holiday updated")
        end

        def destroy
          holiday = @calendar.holidays.find(params[:id])
          holiday.destroy!
          render_success(message: "Holiday removed")
        end

        private

        def set_calendar = @calendar = HolidayCalendar.find(params[:holiday_calendar_id])

        def holiday_params
          params.require(:holiday).permit(:name, :date, :holiday_type, :is_half_day, :description)
        end
      end
    end
  end
end
