module Api
  module V1
    module Manage
      class WorkflowStepsController < Api::BaseController
        before_action -> { authorize!("workflow", "update") }
        before_action :set_definition
        before_action :set_step, only: [ :update, :destroy ]

        def create
          step = @definition.workflow_steps.create!(step_params)

          render_created(
            message: "Workflow step added",
            step: WorkflowDefinitionSerializer.step(step)
          )
        end

        def update
          @step.update!(step_params)

          render_success(
            message: "Workflow step updated",
            step: WorkflowDefinitionSerializer.step(@step)
          )
        end

        def destroy
          @step.destroy!
          render_success(message: "Workflow step removed")
        end

        private

        def set_definition
          @definition = WorkflowDefinition.find(params[:workflow_definition_id])
        end

        def set_step
          @step = @definition.workflow_steps.find(params[:id])
        end

        def step_params
          params.require(:step).permit(:step_order, :approver_type, :approver_value, :action_on_reject, :auto_escalation_hours)
        end
      end
    end
  end
end
