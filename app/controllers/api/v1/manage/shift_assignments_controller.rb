module Api
  module V1
    module Manage
      class ShiftAssignmentsController < Api::BaseController
        before_action -> { authorize!("shift", "update") }
        before_action :set_assignment, only: [ :update, :destroy ]

        def index
          assignments = ShiftAssignment.includes(:employee, :shift)
          assignments = assignments.where(employee_id: params[:employee_id]) if params[:employee_id].present?
          assignments = assignments.where(shift_id: params[:shift_id]) if params[:shift_id].present?
          assignments = assignments.current if params[:active] == "true"

          render_success(shift_assignments: assignments.map { |sa| serialize(sa) })
        end

        def create
          assignment = ShiftAssignmentService.assign(
            employee_id: params.dig(:shift_assignment, :employee_id),
            shift_id: params.dig(:shift_assignment, :shift_id),
            effective_from: params.dig(:shift_assignment, :effective_from) || Date.current,
            assigned_by: current_user
          )
          render_created(message: "Shift assigned", shift_assignment: serialize(assignment))
        end

        def update
          @assignment.update!(assignment_params)
          render_success(message: "Shift assignment updated", shift_assignment: serialize(@assignment))
        end

        def destroy
          @assignment.destroy!
          render_success(message: "Shift assignment removed")
        end

        private

        def set_assignment
          @assignment = ShiftAssignment.find(params[:id])
        end

        def assignment_params
          params.require(:shift_assignment).permit(:employee_id, :shift_id, :effective_from, :effective_to)
        end

        def serialize(sa)
          {
            id: sa.id,
            employee: sa.employee ? EmployeeSerializer.basic(sa.employee) : nil,
            shift: sa.shift ? ShiftSerializer.basic(sa.shift) : nil,
            effective_from: sa.effective_from,
            effective_to: sa.effective_to,
            assigned_by: sa.assigned_by_id,
            created_at: sa.created_at
          }
        end
      end
    end
  end
end
