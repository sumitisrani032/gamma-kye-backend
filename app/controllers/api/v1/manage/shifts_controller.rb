module Api
  module V1
    module Manage
      class ShiftsController < Api::BaseController
        before_action -> { authorize!("shift", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("shift", "create") }, only: [ :create ]
        before_action -> { authorize!("shift", "update") }, only: [ :update ]
        before_action -> { authorize!("shift", "delete") }, only: [ :destroy ]
        before_action :set_shift, only: [ :show, :update, :destroy ]

        def index
          shifts = Shift.all
          shifts = shifts.active if params[:active] == "true"
          render_success(shifts: shifts.map { |s| ShiftSerializer.basic(s) })
        end

        def show
          render_success(shift: ShiftSerializer.basic(@shift))
        end

        def create
          shift = Shift.create!(shift_params)
          render_created(message: "Shift created", shift: ShiftSerializer.basic(shift))
        end

        def update
          @shift.update!(shift_params)
          render_success(message: "Shift updated", shift: ShiftSerializer.basic(@shift))
        end

        def destroy
          @shift.destroy!
          render_success(message: "Shift deleted")
        end

        private

        def set_shift = @shift = Shift.find(params[:id])

        def shift_params
          params.require(:shift).permit(:name, :code, :start_time, :end_time, :grace_minutes,
            :half_day_hours, :full_day_hours, :is_night_shift, :is_flexible, :min_hours,
            :is_default, :is_active, weekly_offs: [])
        end
      end
    end
  end
end
