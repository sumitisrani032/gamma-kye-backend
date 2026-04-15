module Api
  module V1
    module Manage
      class HolidayCalendarsController < Api::BaseController
        before_action -> { authorize!("holiday_calendar", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("holiday_calendar", "create") }, only: [ :create ]
        before_action -> { authorize!("holiday_calendar", "update") }, only: [ :update ]
        before_action -> { authorize!("holiday_calendar", "delete") }, only: [ :destroy ]
        before_action :set_calendar, only: [ :show, :update, :destroy ]

        def index
          calendars = HolidayCalendar.includes(:holidays, :location)
          calendars = calendars.for_year(params[:year].to_i) if params[:year].present?
          render_success(holiday_calendars: calendars.map { |c| HolidayCalendarSerializer.basic(c) })
        end

        def show
          render_success(holiday_calendar: HolidayCalendarSerializer.detailed(@calendar))
        end

        def create
          calendar = HolidayCalendar.create!(calendar_params)
          render_created(message: "Holiday calendar created", holiday_calendar: HolidayCalendarSerializer.basic(calendar))
        end

        def update
          @calendar.update!(calendar_params)
          render_success(message: "Holiday calendar updated", holiday_calendar: HolidayCalendarSerializer.basic(@calendar))
        end

        def destroy
          @calendar.destroy!
          render_success(message: "Holiday calendar deleted")
        end

        private

        def set_calendar = @calendar = HolidayCalendar.find(params[:id])

        def calendar_params
          params.require(:holiday_calendar).permit(:name, :year, :location_id, :is_active)
        end
      end
    end
  end
end
