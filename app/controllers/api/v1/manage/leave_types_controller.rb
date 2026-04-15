module Api
  module V1
    module Manage
      class LeaveTypesController < Api::BaseController
        before_action -> { authorize!("leave_type", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("leave_type", "create") }, only: [ :create ]
        before_action -> { authorize!("leave_type", "update") }, only: [ :update ]
        before_action -> { authorize!("leave_type", "delete") }, only: [ :destroy ]
        before_action :set_leave_type, only: [ :show, :update, :destroy ]

        def index
          types = LeaveType.all
          types = types.active if params[:active] == "true"
          render_success(leave_types: types.map { |lt| LeaveTypeSerializer.basic(lt) })
        end

        def show
          render_success(leave_type: LeaveTypeSerializer.detailed(@leave_type))
        end

        def create
          lt = LeaveType.create!(leave_type_params)
          render_created(message: "Leave type created", leave_type: LeaveTypeSerializer.detailed(lt))
        end

        def update
          @leave_type.update!(leave_type_params)
          render_success(message: "Leave type updated", leave_type: LeaveTypeSerializer.detailed(@leave_type))
        end

        def destroy
          @leave_type.destroy!
          render_success(message: "Leave type deleted")
        end

        private

        def set_leave_type = @leave_type = LeaveType.find(params[:id])

        def leave_type_params
          params.require(:leave_type).permit(:name, :code, :description, :is_paid, :is_carry_forward,
            :max_carry_forward_days, :is_encashable, :max_encashment_days, :is_half_day_allowed,
            :is_negative_balance_allowed, :max_negative_days, :requires_attachment,
            :min_days_before_application, :max_consecutive_days, :gender_applicable, :is_active, :color_code)
        end
      end
    end
  end
end
