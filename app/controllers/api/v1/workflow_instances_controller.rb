module Api
  module V1
    class WorkflowInstancesController < Api::BaseController
      before_action :set_instance, only: [ :show, :approve, :reject, :cancel ]

      def index
        instances = WorkflowInstance.includes(:initiated_by)
                                    .order(created_at: :desc)

        instances = instances.where(status: params[:status]) if params[:status].present?
        instances = instances.for_entity(params[:entity_type], params[:entity_id]) if params[:entity_type].present? && params[:entity_id].present?

        # Show workflows initiated by current user (employee tracking their requests)
        instances = instances.where(initiated_by: current_user) if params[:my_requests] == "true"

        # Show pending steps assigned to current user (approvals inbox)
        if params[:my_pending] == "true"
          instance_ids = WorkflowStepInstance.pending
                           .where(assigned_to: current_user)
                           .select(:workflow_instance_id)
          instances = instances.where(id: instance_ids)
        end

        render_success(
          workflow_instances: instances.map { |i| WorkflowInstanceSerializer.basic(i) }
        )
      end

      def show
        render_success(
          workflow_instance: WorkflowInstanceSerializer.detailed(@instance)
        )
      end

      def approve
        step_instance = @instance.current_step_instance
        return render_error("No pending step found", status: :unprocessable_entity) unless step_instance

        WorkflowService.approve_step(
          step_instance: step_instance,
          user: current_user,
          comments: params[:comments]
        )

        render_success(
          message: "Step approved",
          workflow_instance: WorkflowInstanceSerializer.detailed(@instance.reload)
        )
      rescue WorkflowService::InvalidTransition => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def reject
        step_instance = @instance.current_step_instance
        return render_error("No pending step found", status: :unprocessable_entity) unless step_instance

        WorkflowService.reject_step(
          step_instance: step_instance,
          user: current_user,
          comments: params[:comments]
        )

        render_success(
          message: "Step rejected",
          workflow_instance: WorkflowInstanceSerializer.detailed(@instance.reload)
        )
      rescue WorkflowService::InvalidTransition => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def cancel
        unless @instance.initiated_by_id == current_user.id
          return render_error("You can only cancel workflows you initiated", status: :forbidden)
        end

        # Route through the entity service so the underlying request
        # (leave_request / wfh_request / regularization) is also cancelled.
        # Without this, the workflow ends up "cancelled" but the request stays
        # "pending" — and the My Requests view shows stale data.
        WorkflowService.cancel_with_entity(instance: @instance, reason: params[:reason])

        render_success(
          message: "Cancelled",
          workflow_instance: WorkflowInstanceSerializer.basic(@instance.reload)
        )
      rescue WorkflowService::InvalidTransition,
             LeaveService::LeaveError,
             WfhService::WfhError,
             AttendanceRegularizationService::RegularizationError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      private

      def set_instance
        @instance = WorkflowInstance.find(params[:id])
      end
    end
  end
end
